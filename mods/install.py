"""Установка и удаление доработок на Qingping Air Monitor 2 с прошивкой 4.5.6_0182.

    python install.py                установить или обновить
    python install.py --remove       удалить и вернуть заводское поведение
    python install.py --check        только проверить прибор, ничего не меняя
    --ip 192.168.1.5                 адрес прибора (без него найдёт по USB или в сети)
    --yes                            не переспрашивать
"""
import argparse
import concurrent.futures
import hashlib
import io
import os
import shutil
import socket
import struct
import subprocess
import sys
import tempfile
import time
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import screens  # noqa: E402

FIRMWARE = "4.5.6_0182"
PLATFORM_TOOLS = "https://dl.google.com/android/repository/platform-tools-latest-%s.zip"
APP_SHA256 = "14854701bc24cb7148144cd204e3e4dad44fb4b4bb8913ddd17a45bae2b7237e"
WATCHDOG_SHA256 = "cb43ac5824c74881aa3db7daedeb3a9860f21fba28a9b1eaada2033ca810c587"
APP = "/qingping/bin/QingSnow2App"
WATCHDOG = "/qingping/bin/watchdog.sh"
FACTORY_LINE = "\t\t/qingping/bin/QingSnow2App -platform eglfs  &\n"
OUR_LINE = ("\t\tif [ -f /data/mods/run.sh ]; then sh /data/mods/run.sh -platform eglfs & "
            "else /qingping/bin/QingSnow2App -platform eglfs & fi\n")
ADB = None
SERIAL = None


def stop(message):
    raise SystemExit("\nОстановлено: " + message)


def find_adb(yes):
    local = os.path.join(ROOT, "platform-tools", "adb.exe" if os.name == "nt" else "adb")
    if os.path.exists(local):
        return local
    found = shutil.which("adb")
    if found:
        return found
    url = PLATFORM_TOOLS % {"win32": "windows", "darwin": "darwin"}.get(sys.platform, "linux")
    print("Нужна программа adb от Google (Android SDK Platform-Tools, около 8 МБ):\n" + url +
          "\nЕё условия: https://developer.android.com/tools/releases/platform-tools")
    confirm("Скачать её в папку проекта?", yes)
    with urllib.request.urlopen(url, timeout=120) as answer:
        zipfile.ZipFile(io.BytesIO(answer.read())).extractall(ROOT)
    if os.name != "nt":
        os.chmod(local, 0o755)
    return local


def run(*args, timeout=180):
    return subprocess.run([ADB] + list(args), capture_output=True, timeout=timeout)


def adb(*args, check=True):
    done = run("-s", SERIAL, *args)
    if check and done.returncode:
        stop("команда adb %s не выполнилась: %s" % (args[0], done.stderr.decode("utf-8", "replace").strip()))
    return done.stdout.decode("utf-8", "replace").replace("\r", "")


def is_qingping(serial):
    try:
        done = run("-s", serial, "shell", "test -f %s && echo qingping" % APP, timeout=15)
    except subprocess.TimeoutExpired:
        return False
    return b"qingping" in done.stdout


def on_usb():
    rows = [line.split("\t") for line in run("devices").stdout.decode().splitlines()[1:]]
    return [row[0] for row in rows
            if len(row) == 2 and row[1].strip() == "device" and ":" not in row[0] and is_qingping(row[0])]


def home_networks():
    addresses = set()
    try:
        addresses.update(socket.gethostbyname_ex(socket.gethostname())[2])
    except OSError:
        pass
    with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as probe:
        try:
            probe.connect(("192.0.2.1", 9))  # sends nothing, only tells which address would be used
            addresses.add(probe.getsockname()[0])
        except OSError:
            pass
    home = ("192.168.", "10.") + tuple("172.%d." % n for n in range(16, 32))
    return sorted({a.rsplit(".", 1)[0] for a in addresses if a.startswith(home)})


def speaks_adb(host):
    """Does the host answer an ADB greeting? (A VPN may accept a plain connection to any address.)"""
    hello = b"host::\0"
    packet = struct.pack("<6I", 0x4E584E43, 0x01000000, 4096, len(hello), sum(hello), 0xB1A7B1BC) + hello
    try:
        with socket.create_connection((host, 5555), timeout=1.5) as probe:
            probe.sendall(packet)
            return probe.recv(4) in (b"CNXN", b"AUTH")
    except OSError:
        return False


def in_network():
    hosts = ["%s.%d" % (network, n) for network in home_networks() for n in range(1, 255)]
    with concurrent.futures.ThreadPoolExecutor(256) as pool:
        answered = [host for host, yes in zip(hosts, pool.map(speaks_adb, hosts)) if yes]
    found = []
    for host in answered:
        serial = host + ":5555"
        try:
            run("connect", serial, timeout=15)
        except subprocess.TimeoutExpired:
            continue
        if is_qingping(serial):
            found.append(serial)
        else:
            run("disconnect", serial)
    return found


def connect(ip, yes):
    global ADB, SERIAL
    ADB = find_adb(yes)
    if ip is None:
        usb = on_usb()
        if len(usb) == 1:
            SERIAL = usb[0]
            return
        ip = input("Адрес прибора (или просто Enter, чтобы найти его в вашей сети): ").strip()
    if ip:
        SERIAL = ip if ":" in ip else ip + ":5555"
        run("connect", SERIAL, timeout=30)
    else:
        print("Ищу прибор в вашей сети...")
        found = in_network()
        if len(found) != 1:
            stop("найдено приборов: %d. Проверьте, что на приборе включена отладка, или введите его адрес." % len(found))
        SERIAL = found[0]
        print("Нашёл прибор: " + SERIAL.split(":")[0])
    if adb("get-state", check=False).strip() != "device":
        stop("прибор не отвечает. Проверьте, что на нём включена отладка и адрес верный.")


def sha(data):
    return hashlib.sha256(data).hexdigest()


def device_sha(path):
    return adb("shell", "sha256sum %s 2>/dev/null" % path, check=False).split(" ")[0]


def read_device(path):
    with tempfile.TemporaryDirectory() as folder:
        local = os.path.join(folder, "file")
        adb("pull", path, local)
        with open(local, "rb") as f:
            return f.read()


def push(data, path):
    with tempfile.TemporaryDirectory() as folder:
        local = os.path.join(folder, "file")
        with open(local, "wb") as f:
            f.write(data)
        adb("push", local, path + ".new")
    if device_sha(path + ".new") != sha(data):
        stop("файл %s передался с ошибкой, ничего не заменено. Запустите ещё раз." % path)
    adb("shell", "chmod 755 %s.new && mv %s.new %s && sync" % (path, path, path))


def watchdog_state():
    """-> ('factory' | 'installed' | 'unknown', factory bytes or None)."""
    current = read_device(WATCHDOG)
    if sha(current) == WATCHDOG_SHA256:
        return "factory", current
    back = current.replace(OUR_LINE.encode(), FACTORY_LINE.encode())
    if back != current and sha(back) == WATCHDOG_SHA256:
        return "installed", back
    return "unknown", None


def confirm(question, yes):
    if not yes and input(question + " (да/нет): ").strip().lower() not in ("да", "д", "yes", "y"):
        stop("вы не подтвердили, ничего не изменено.")


def reboot_and_wait():
    adb("shell", "sync; reboot", check=False)
    print("Прибор перезагружается, ждём (до 6 минут)...")
    for _ in range(36):
        time.sleep(10)
        if ":" in SERIAL:
            run("disconnect", SERIAL)
            run("connect", SERIAL, timeout=30)
        up = adb("shell", "cat /proc/uptime", check=False).split()
        if up and up[0].replace(".", "").isdigit() and float(up[0]) < 200 and \
                adb("shell", "pidof QingSnow2App", check=False).strip():
            return
    stop("прибор не вернулся за 6 минут. Проверьте его и запустите --check.")


def restart_program():
    # the factory watchdog reboots the device on two restarts within a minute
    age = adb("shell", "ps -o etimes= -p $(pidof QingSnow2App)", check=False).strip()
    if age.isdigit() and int(age) < 90:
        time.sleep(90 - int(age))
    adb("shell", "kill -9 $(pgrep -f '^sh /data/mods/battery.sh') 2>/dev/null; sync; "
        "kill $(pidof QingSnow2App)", check=False)
    time.sleep(30)


def loaded():
    pid = (adb("shell", "pidof QingSnow2App", check=False).split() or [""])[0]
    if not pid or "libqpmods" not in adb("shell", "cat /proc/%s/maps" % pid, check=False):
        return False
    word = adb("shell", "dd if=/proc/%s/mem bs=1 skip=$((0x57ffbc)) count=4 2>/dev/null | od -An -tx1" % pid)
    return word.split() == ["c0", "03", "5f", "d6"]


def install(yes):
    if device_sha(APP) != APP_SHA256:
        stop("на приборе другая прошивка. Доработки сделаны только для %s, ничего не изменено." % FIRMWARE)
    state, factory = watchdog_state()
    if state == "unknown":
        stop("файл запуска %s изменён кем-то другим, ничего не изменено." % WATCHDOG)
    print("Прибор подходит: прошивка %s, доработки %s."
          % (FIRMWARE, "уже стоят, будут обновлены" if state == "installed" else "не стоят"))
    confirm("Установить? Прибор должен быть на зарядке", yes)
    os.makedirs(os.path.join(ROOT, "backup"), exist_ok=True)
    with open(os.path.join(ROOT, "backup", "watchdog.sh"), "wb") as f:
        f.write(factory)
    print("Беру экраны из программы вашего прибора...")
    app = read_device(APP)
    if sha(app) != APP_SHA256:
        stop("программа скачалась с ошибкой, запустите ещё раз.")
    files = {"screens.bin": screens.pack(app), "libqpmods.so": None, "run.sh": None, "battery.sh": None}
    for name, folder in (("libqpmods.so", HERE), ("run.sh", os.path.join(HERE, "device")),
                         ("battery.sh", os.path.join(HERE, "device"))):
        with open(os.path.join(folder, name), "rb") as f:
            data = f.read()
        files[name] = data.replace(b"\r\n", b"\n") if name.endswith(".sh") else data
    print("Копирую на прибор...")
    adb("shell", "mkdir -p /data/mods; rm -f /data/mods/disabled; echo 0 > /data/mods/fails")
    for name, data in files.items():
        push(data, "/data/mods/" + name)
    if state == "factory":
        adb("shell", "test -e %s.orig || cp %s %s.orig" % (WATCHDOG, WATCHDOG, WATCHDOG))
        if device_sha(WATCHDOG + ".orig") != WATCHDOG_SHA256:
            stop("запасная копия файла запуска не заводская, ничего не заменено.")
        push(factory.replace(FACTORY_LINE.encode(), OUR_LINE.encode()), WATCHDOG)
        reboot_and_wait()
        time.sleep(20)
    else:
        restart_program()
    if not loaded():
        stop("доработки не загрузились. Запустите удаление (remove) и напишите, что произошло.")
    print("\nГотово. Настройки появились в обычных меню прибора.")


def remove(yes):
    current = read_device(WATCHDOG)
    # only our line is put back: after a firmware update the rest of the file is the new firmware's
    restored = current.replace(OUR_LINE.encode(), FACTORY_LINE.encode())
    confirm("Удалить доработки и их настройки, перезагрузить прибор?", yes)
    if restored != current:
        push(restored, WATCHDOG)
    adb("shell", "pkill -f '^sh /data/mods/battery.sh'; sleep 6; rm -rf /data/mods /data/etc/mods.ini "
        "/tmp/qp_battery /tmp/qp_outdoor.json; sync", check=False)
    reboot_and_wait()
    print("\nГотово: прибор работает как с завода.")


def main():
    parser = argparse.ArgumentParser(add_help=True)
    parser.add_argument("--ip")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--remove", action="store_true")
    parser.add_argument("--yes", action="store_true")
    options = parser.parse_args()
    connect(options.ip, options.yes)
    if options.remove:
        remove(options.yes)
    elif options.check:
        print("Прошивка подходит:", device_sha(APP) == APP_SHA256)
        print("Доработки:", {"factory": "не стоят", "installed": "стоят", "unknown": "файл запуска изменён"}
              [watchdog_state()[0]])
    else:
        install(options.yes)


if __name__ == "__main__":
    main()
