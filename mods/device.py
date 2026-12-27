"""The device over adb: finding it by USB or in the network, running commands, moving files."""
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
import urllib.request
import zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLATFORM_TOOLS = "https://dl.google.com/android/repository/platform-tools-latest-%s.zip"
# prints "qingping" on a Qingping monitor, whichever model and firmware it is and wherever that keeps its program:
# the program is QingSnow2App on the CGS2 and SnowApp on the CGS1
IS_QINGPING = ("{ grep -qs CLEARGRASS /oem/etc/os-release /etc/os-release || pidof QingSnow2App SnowApp || [ -d /qingping ]; } "
               ">/dev/null 2>&1 && echo qingping")
ADB = None
SERIAL = None


def stop(message):
    raise SystemExit("\nОстановлено: " + message)


def confirm(question, yes):
    if not yes and input(question + " (да/нет): ").strip().lower() not in ("да", "д", "yes", "y"):
        stop("вы не подтвердили, ничего не изменено.")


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
    try:
        return subprocess.run([ADB] + list(args), capture_output=True, timeout=timeout)
    except subprocess.TimeoutExpired:
        return subprocess.CompletedProcess(args, -1, b"", ("нет ответа за %d с" % timeout).encode("utf-8"))


def adb(*args, check=True):
    done = run("-s", SERIAL, *args)
    if check and done.returncode:
        stop("команда adb %s не выполнилась: %s" % (args[0], done.stderr.decode("utf-8", "replace").strip()))
    return done.stdout.decode("utf-8", "replace").replace("\r", "")


def is_qingping(serial):
    return b"qingping" in run("-s", serial, "shell", IS_QINGPING, timeout=15).stdout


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
    """Does the host let adb in at once? The monitor does. Phones and TVs ask for permission (AUTH) and are
    skipped, so they show no prompt; a VPN that accepts a connection to any address does not answer at all."""
    hello = b"host::\0"
    packet = struct.pack("<6I", 0x4E584E43, 0x01000000, 4096, len(hello), sum(hello), 0xB1A7B1BC) + hello
    try:
        with socket.create_connection((host, 5555), timeout=1.5) as probe:
            probe.sendall(packet)
            return probe.recv(4) == b"CNXN"
    except OSError:
        return False


def in_network():
    hosts = ["%s.%d" % (network, n) for network in home_networks() for n in range(1, 255)]
    with concurrent.futures.ThreadPoolExecutor(256) as pool:
        answered = [host for host, yes in zip(hosts, pool.map(speaks_adb, hosts)) if yes]
    found = []
    for host in answered:
        serial = host + ":5555"
        if run("connect", serial, timeout=15).returncode == 0 and is_qingping(serial):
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


def reconnect():
    """After a reboot a device in the network has to be connected again."""
    if ":" in SERIAL:
        run("disconnect", SERIAL)
        run("connect", SERIAL, timeout=30)


def sha(data):
    return hashlib.sha256(data).hexdigest()


def device_sha(path):
    return adb("shell", "sha256sum %s 2>/dev/null" % path, check=False).split(" ")[0]


def read_device(path):
    """The file's bytes, or None if it cannot be read."""
    with tempfile.TemporaryDirectory() as folder:
        local = os.path.join(folder, "file")
        if run("-s", SERIAL, "pull", path, local).returncode:
            return None
        with open(local, "rb") as f:
            return f.read()


def read_folder(folder, names):
    """name -> bytes of these files of one folder, those that can be read."""
    with tempfile.TemporaryDirectory() as local:
        for i in range(0, len(names), 100):
            run("-s", SERIAL, "pull", *["%s/%s" % (folder, name) for name in names[i:i + 100]], local)
        found = {}
        for name in names:
            if os.path.isfile(os.path.join(local, name)):
                with open(os.path.join(local, name), "rb") as f:
                    found[name] = f.read()
        return found


def push(data, path):
    with tempfile.TemporaryDirectory() as folder:
        local = os.path.join(folder, "file")
        with open(local, "wb") as f:
            f.write(data)
        adb("push", local, path + ".new")
    if device_sha(path + ".new") != sha(data):
        stop("файл %s передался с ошибкой, ничего не заменено. Запустите ещё раз." % path)
    adb("shell", "chmod 755 %s.new && mv %s.new %s && sync" % (path, path, path))
