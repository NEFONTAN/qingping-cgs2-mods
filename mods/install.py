"""Установка и удаление доработок на Qingping Air Monitor 2 с прошивкой 4.5.6_0182, 4.5.6_0181 или 4.5.6_0175.

    python install.py                установить или обновить
    python install.py --remove       удалить и вернуть заводское поведение
    python install.py --check        только проверить прибор, ничего не меняя
    python install.py --report       собрать отчёт о прошивке прибора (для другой версии), ничего не меняя
    --ip 192.168.1.5                 адрес прибора (без него найдёт по USB или в сети)
    --yes                            не переспрашивать
"""
import argparse
import os
import sys
import time

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import device  # noqa: E402
import report  # noqa: E402
import screens  # noqa: E402
from device import adb, confirm, device_sha, push, read_device, sha, stop  # noqa: E402

FIRMWARE = "4.5.6_0182 и 4.5.6_0175"  # the program is the same file in both
SUPPORTED = "4.5.6_0182, 4.5.6_0181 и 4.5.6_0175"  # every firmware, for the messages
APP_SHA256 = "14854701bc24cb7148144cd204e3e4dad44fb4b4bb8913ddd17a45bae2b7237e"
WATCHDOG_SHA256 = ("cb43ac5824c74881aa3db7daedeb3a9860f21fba28a9b1eaada2033ca810c587",  # factory, 0182
                   "f9ff37300ae51ebee233e461a2bb01358927fe5bcce5ff9f7f1e77734c6fbaab")  # factory, 0175
APP = "/qingping/bin/QingSnow2App"
WATCHDOG = "/qingping/bin/watchdog.sh"
FACTORY_LINE = "\t\t/qingping/bin/QingSnow2App -platform eglfs  &\n"
OUR_LINE = ("\t\tif [ -f /data/mods/run.sh ]; then sh /data/mods/run.sh -platform eglfs & "
            "else /qingping/bin/QingSnow2App -platform eglfs & fi\n")
# CHECK_UPDATE_AUTO in native/lib.rs: the add-on turns its first instruction into "ret" once its hooks are on
UPDATE_CHECK = 0x57FFBC
# every program the add-on is made for: its checksum -> (the firmware, where UPDATE_CHECK is in it). 4.5.6_0181 is a
# build of its own: native/lib.rs and the screens builders keep its addresses and tables apart
PROGRAMS = {APP_SHA256: (FIRMWARE, UPDATE_CHECK),
            "715abe67c1f4395c80a703d692de5fb69fa66b3e6db6213b0d6f4054ac0ec86f": ("4.5.6_0181", 0x585A7C)}
RET = ["c0", "03", "5f", "d6"]


def read_watchdog():
    current = read_device(WATCHDOG)
    if current is None:
        stop("не удалось прочитать файл запуска %s, ничего не изменено." % WATCHDOG)
    return current


def watchdog_state():
    """-> ('factory' | 'installed' | 'unknown', factory bytes or None)."""
    current = read_watchdog()
    if sha(current) in WATCHDOG_SHA256:
        return "factory", current
    back = current.replace(OUR_LINE.encode(), FACTORY_LINE.encode())
    if back != current and sha(back) in WATCHDOG_SHA256:
        return "installed", back
    return "unknown", None


def boot_id():
    return adb("shell", "cat /proc/sys/kernel/random/boot_id", check=False).strip()


def reboot_and_wait():
    before = boot_id()
    adb("shell", "sync; reboot", check=False)
    print("Прибор перезагружается, ждём (до 6 минут)...")
    deadline = time.time() + 360
    while time.time() < deadline:
        time.sleep(10)
        device.reconnect()
        now = boot_id()
        if now and now != before and adb("shell", "pidof QingSnow2App", check=False).strip():
            return
    stop("прибор не вернулся за 6 минут. Проверьте его и запустите --check.")


def loaded(update_check):
    pid = (adb("shell", "pidof QingSnow2App", check=False).split() or [""])[0]
    if not pid or "libqpmods" not in adb("shell", "cat /proc/%s/maps" % pid, check=False):
        return False
    word = adb("shell", "dd if=/proc/%s/mem bs=1 skip=%d count=4 2>/dev/null | od -An -tx1" % (pid, update_check))
    return word.split() == RET


def install(yes):
    program = device_sha(APP)
    if program not in PROGRAMS:
        stop("на приборе другая прошивка. Доработки сделаны только для %s, ничего не изменено.\n"
             "Отчёт о прошивке прибора собирает check.bat (python3 mods/install.py --report)." % SUPPORTED)
    state, factory = watchdog_state()
    if state == "unknown":
        stop("файл запуска %s изменён кем-то другим, ничего не изменено." % WATCHDOG)
    print("Прибор подходит: прошивка %s, доработки %s."
          % (report.firmware_version() or PROGRAMS[program][0], "уже стоят, будут обновлены" if state == "installed" else "не стоят"))
    confirm("Установить? Прибор должен быть на зарядке", yes)
    os.makedirs(os.path.join(device.ROOT, "backup"), exist_ok=True)
    with open(os.path.join(device.ROOT, "backup", "watchdog.sh"), "wb") as f:
        f.write(factory)
    print("Беру экраны из программы вашего прибора...")
    app = read_device(APP)
    if app is None or sha(app) != program:
        stop("программа не скачалась с прибора целиком, запустите ещё раз.")
    files = {"screens.bin": screens.pack(app)}
    for name, folder in (("libqpmods.so", HERE), ("run.sh", os.path.join(HERE, "device")),
                         ("battery.sh", os.path.join(HERE, "device")), ("radio.sh", os.path.join(HERE, "device")),
                         ("qpmeter", HERE), ("qpbuild", HERE), ("update.sh", os.path.join(HERE, "device")),
                         ("qpclap", HERE), ("clap.sh", os.path.join(HERE, "device")),
                         ("VERSION", HERE)):
        with open(os.path.join(folder, name), "rb") as f:
            data = f.read()
        files[name] = data.replace(b"\r\n", b"\n") if name.endswith((".sh", "VERSION")) else data
    print("Копирую на прибор...")
    adb("shell", "mkdir -p /data/mods; rm -f /data/mods/disabled /data/mods/fresh; echo 0 > /data/mods/fails")
    for name, data in files.items():
        push(data, "/data/mods/" + name)
    if state == "factory":
        adb("shell", "test -e %s.orig || cp %s %s.orig" % (WATCHDOG, WATCHDOG, WATCHDOG))
        if device_sha(WATCHDOG + ".orig") not in WATCHDOG_SHA256:
            stop("запасная копия файла запуска не заводская, ничего не заменено.")
        push(factory.replace(FACTORY_LINE.encode(), OUR_LINE.encode()), WATCHDOG)
    else:
        adb("shell", "pkill -f '^sh /data/mods/battery.sh' 2>/dev/null", check=False)
        adb("shell", "pkill -f '^sh /data/mods/radio.sh' 2>/dev/null", check=False)
        adb("shell", "pkill -f '^sh /data/mods/update.sh' 2>/dev/null", check=False)
        adb("shell", "pkill -f '^sh /data/mods/clap.sh' 2>/dev/null", check=False)
    # a full restart also for an update: restarting only the program once left a device hung
    reboot_and_wait()
    time.sleep(20)
    if not loaded(PROGRAMS[program][1]):
        stop("доработки не загрузились. Запустите удаление (remove) и напишите, что произошло.")
    print("\nГотово. Настройки появились в обычных меню прибора.")


# what the charge limit helper set in the charger, if it had no time to undo it: as charger_back in run.sh
CHARGER_BACK = ('ours=; [ "$(i2cget -f -y 0 0x20 0xe9)" = 0x10 ] && i2cset -f -y 0 0x20 0xe9 0xff && ours=1; '
                'case $(i2cget -f -y 0 0x20 0xe4) in 0x20|0x80) i2cset -f -y 0 0x20 0xe4 0xa0; ours=1 ;; esac; '
                '[ -z "$ours" ] || { i2cset -f -y 0 0x20 0xe6 0x00; sleep 0.5; i2cset -f -y 0 0x20 0xe6 0x40; }; ')


def remove(yes):
    current = read_watchdog()
    # only our line is put back: after a firmware update the rest of the file is the new firmware's
    restored = current.replace(OUR_LINE.encode(), FACTORY_LINE.encode())
    confirm("Удалить доработки и их настройки, перезагрузить прибор?", yes)
    if restored != current:
        push(restored, WATCHDOG)
    spare = " %s.orig" % WATCHDOG if device_sha(WATCHDOG) in WATCHDOG_SHA256 else ""
    adb("shell", "pkill -f '^sh /data/mods/radio.sh'; pkill -f '^sh /data/mods/update.sh'; "
        "pkill -f '^sh /data/mods/battery.sh'; pkill -f '^sh /data/mods/clap.sh'; sleep 6; " + CHARGER_BACK +
        "rm -rf /data/mods /data/mods.prev /data/mods.bad /data/mods.new /data/etc/mods.ini /tmp/qp_battery* "
        "/tmp/qp_outdoor.json /tmp/qp_radio* /tmp/qp_update* /tmp/qp_clap*%s; sync" % spare,
        check=False)
    reboot_and_wait()
    print("\nГотово: прибор работает как с завода.")


def main():
    parser = argparse.ArgumentParser(add_help=True)
    parser.add_argument("--ip")
    parser.add_argument("--check", action="store_true")
    parser.add_argument("--report", action="store_true")
    parser.add_argument("--remove", action="store_true")
    parser.add_argument("--yes", action="store_true")
    options = parser.parse_args()
    device.connect(options.ip, options.yes)
    if options.report:
        report.run()
    elif options.remove:
        remove(options.yes)
    elif options.check:
        print("Прошивка подходит:", "да" if device_sha(APP) in PROGRAMS else "нет")
        print("Доработки:", {"factory": "не стоят", "installed": "стоят", "unknown": "файл запуска изменён"}
              [watchdog_state()[0]])
    else:
        install(options.yes)


if __name__ == "__main__":
    main()
