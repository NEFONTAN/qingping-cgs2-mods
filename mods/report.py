"""Отчёт о прошивке прибора: чем она отличается от той, для которой сделаны доработки. На прибор ничего не пишет.

Запуск: check.bat (или python mods/install.py --report). Читаются только файлы прошивки: настройки, пароли и ключи
не берутся.
"""
import bisect
import hashlib
import json
import os
import re
import struct
import zipfile

import device
import screens

HERE = os.path.dirname(os.path.abspath(__file__))
MANIFEST = os.path.join(HERE, "firmware.json")
PROGRAM_FOLDERS = ("/qingping/bin", "/oem/bin")
PROGRAMS = ("QingSnow2App", "SnowApp")  # the CGS2's and the CGS1's


class Program:
    """An aarch64 ELF file: named functions, import stubs and Qt resources."""

    def __init__(self, blob):
        if blob[:5] != b"\x7fELF\x02" or blob[18:20] != b"\xb7\x00":
            raise ValueError("это не 64-битная программа ARM")
        self.blob = blob
        phoff = struct.unpack_from("<Q", blob, 32)[0]
        phsize, phcount = struct.unpack_from("<HH", blob, 54)
        self.loads = []
        for i in range(phcount):
            kind, _, off, va, _, filesz = struct.unpack_from("<IIQQQQ", blob, phoff + i * phsize)
            if kind == 1:
                self.loads.append((va, va + filesz, off))
        shoff = struct.unpack_from("<Q", blob, 40)[0]
        shsize, shcount, shnames = struct.unpack_from("<HHH", blob, 58)
        headers = [struct.unpack_from("<IIQQQQIIQQ", blob, shoff + i * shsize) for i in range(shcount)]
        names = headers[shnames][4]
        self.sections = {self.text(names + h[0]): h for h in headers}
        self.functions, self.sizes = {}, {}
        for table in (".dynsym", ".symtab"):
            if table not in self.sections:
                continue
            head = self.sections[table]
            strings = headers[head[6]][4]
            for i in range(head[5] // 24):
                name, info, _, _, value, size = struct.unpack_from("<IBBHQQ", blob, head[4] + i * 24)
                if info & 15 == 2 and value:
                    text = self.text(strings + name)
                    self.functions[text] = value
                    self.sizes[text] = size
        self.starts = sorted(set(self.functions.values()))
        self.stubs = self.import_stubs(headers)

    def text(self, offset):
        return self.blob[offset:self.blob.index(b"\0", offset)].decode("utf-8", "replace")

    def offset(self, address):
        for start, end, off in self.loads:
            if start <= address < end:
                return address - start + off
        raise ValueError("address %x is not in the file" % address)

    def word(self, address):
        return struct.unpack_from("<I", self.blob, self.offset(address))[0]

    def function_at(self, address):
        i = bisect.bisect_right(self.starts, address) - 1
        start = self.starts[i]
        for name, value in self.functions.items():
            if value == start and address < start + max(self.sizes[name], 4):
                return name, address - start
        return None, 0

    def import_stubs(self, headers):
        """import name -> address of its stub in .plt."""
        if ".rela.plt" not in self.sections:
            return {}
        rela, plt = self.sections[".rela.plt"], self.sections[".plt"]
        symbols = headers[rela[6]]
        strings = headers[symbols[6]][4]
        slots = {}
        for i in range(rela[5] // 24):
            where, info = struct.unpack_from("<QQ", self.blob, rela[4] + i * 24)
            name = struct.unpack_from("<I", self.blob, symbols[4] + (info >> 32) * 24)[0]
            slots[where] = self.text(strings + name)
        stubs = {}
        for address in range(plt[3] + 32, plt[3] + plt[5], 16):
            first, second = self.word(address), self.word(address + 4)
            if first & 0x9F000000 == 0x90000000:
                slot = page_of(address, first) + ((second >> 10) & 0xFFF) * 8
                if slot in slots:
                    stubs[slots[slot]] = address
        return stubs

    def fingerprint(self, name):
        """The code of a function with everything that depends on where things were placed blanked out."""
        start, size = self.functions[name], self.sizes[name]
        out, pages = bytearray(), set()
        for address in range(start, start + size, 4):
            word = self.word(address)
            kept = word
            if word & 0x7C000000 == 0x14000000:  # b, bl
                offset = word & 0x03FFFFFF
                offset -= (offset & 0x02000000) << 1
                if not start <= address + offset * 4 < start + size:
                    kept = word & 0xFC000000
            elif word & 0x1F000000 == 0x10000000:  # adr, adrp
                kept = word & 0x9F00001F
                pages.add(word & 31)
            else:
                base = (word >> 5) & 31
                add = word & 0x7F000000 == 0x11000000
                load_store = word & 0x3B000000 == 0x39000000
                if (add or load_store) and base in pages:
                    kept = word & ~(0xFFF << 10)
                if not (load_store and not word & 0x00C00000):
                    pages.discard(word & 31)
            out += struct.pack("<I", kept)
        return digest(bytes(out))

    def bundles(self):
        """(tree, names, data, version) file offsets of the Qt resource tables, as screens.extract takes them."""
        found = []
        for name, start in self.functions.items():
            if not re.match(r"_Z\d+qInitResources_\w+v$", name):
                continue
            values, pages = {0: 2}, {}
            for address in range(start, start + 160, 4):
                word = self.word(address)
                rd, rn = word & 31, (word >> 5) & 31
                if word & 0x7C000000 == 0x14000000:
                    break
                if word & 0x9F000000 == 0x90000000:
                    pages[rd] = page_of(address, word)
                elif word & 0xFF000000 == 0x91000000 and rn in pages:
                    pages[rd] = values[rd] = pages[rn] + ((word >> 10) & 0xFFF)
                elif word & 0x7F800000 == 0x52800000:
                    values[rd] = (word >> 5) & 0xFFFF
            if all(r in values for r in (1, 2, 3)):
                found.append((self.offset(values[1]), self.offset(values[2]), self.offset(values[3]), values[0]))
        return sorted(found)

    def resources(self):
        """resource path -> bytes, from every resource table."""
        return screens.extract(self.blob, self.bundles())


def page_of(address, word):
    value = ((word >> 29) & 3) | (((word >> 5) & 0x7FFFF) << 2)
    value -= (value & 0x100000) << 1
    return (address & ~0xFFF) + (value << 12)


def digest(blob):
    return hashlib.sha256(blob).hexdigest()[:16]


def compare(app, known):
    """-> (report lines, True if everything the add-on touches is the same)."""
    program = Program(app)
    files = program.resources()
    lines = ["таблицы экранов: %s" % " ".join("%x,%x,%x,%d" % b for b in program.bundles())]

    folder = os.path.join(HERE, "patches")
    ours = sorted({screens.read_patch(os.path.join(folder, entry))[0] for entry in os.listdir(folder)})
    ours.append("LANG_RU.qm")
    differ = [p for p in ours if p not in files or digest(files[p]) != known["files"].get(p)]
    lines.append("")
    lines.append("экраны, которые мы меняем: совпадают %d из %d" % (len(ours) - len(differ), len(ours)))
    lines += ["  отличается: " + p if p in files else "  нет такого: " + p for p in differ]
    changed = sorted(p for p in files if p in known["files"] and digest(files[p]) != known["files"][p])
    added = sorted(set(files) - set(known["files"]))
    removed = sorted(set(known["files"]) - set(files))
    lines.append("все заводские файлы: изменено %d, новых %d, пропало %d" % (len(changed), len(added), len(removed)))
    for label, paths in (("изменён", changed), ("новый", added), ("пропал", removed)):
        lines += ["  %s: %s" % (label, p) for p in paths]

    good, rows = 0, []
    for point in known["points"]:
        if "import" in point:
            address = program.stubs.get(point["import"])
            state = "есть" if address else "НЕТ"
        else:
            name = point["function"]
            start = program.functions.get(name)
            address = start + point["offset"] if start else None
            state = ("НЕТ" if start is None else
                     "совпадает" if program.fingerprint(name) == point["print"] else "ОТЛИЧАЕТСЯ")
        good += state in ("есть", "совпадает")
        word = "%08x" % program.word(address) if address else "-"
        rows.append("  %-22s %-11s %s %s" % (point["key"], state, "%x" % address if address else "-", word))
    lines.append("")
    lines.append("места в коде: совпадают %d из %d" % (good, len(known["points"])))
    lines += rows
    return lines, not differ and good == len(known["points"])


def shell(command):
    return device.adb("shell", command, check=False)


def about(path):
    """What another device is made of: the system, the processor, the screen, the chips. No serial numbers, no addresses."""
    folders = list(PROGRAM_FOLDERS) + ([os.path.dirname(path)] if path else [])
    return shell(
        "cat /oem/etc/os-release /etc/os-release 2>/dev/null; uname -rm; ls -l %s 2>/dev/null; "
        "ls /usr/lib/libQt5* /usr/lib/ld-* /lib/ld-* 2>/dev/null; "
        "echo; grep -i -E '^(hardware|model name|features|cpu part)' /proc/cpuinfo | sort -u; grep MemTotal /proc/meminfo; "
        "for f in /sys/class/graphics/fb0/virtual_size /sys/class/drm/*/modes; do [ -f $f ] && echo \"$f $(head -n 1 $f)\"; done; "
        "grep Name /proc/bus/input/devices; cat /proc/asound/cards; ls /sys/class/backlight /sys/class/power_supply; "
        "for d in /sys/bus/i2c/devices/*; do echo \"$d $(cat $d/name 2>/dev/null)\"; done; df -h / /oem /data 2>/dev/null"
        % " ".join(dict.fromkeys(folders)))


PRIVATE = re.compile(r"\.(log|key|pem|crt|cer|p12|conf|ini|cfg|db|sqlite3?|bak)$|passw|token|secret|wpa_|serial", re.I)
MOST = 60 << 20  # bytes of factory files taken


def factory_files(path):
    """path -> bytes: the factory's program folder, fonts, sounds and start scripts, enough to run its screens on a
    computer. Settings, keys and logs are left out by name, and any file with this device's own address or number in it."""
    top = os.path.dirname(os.path.dirname(path))
    folders = [top + sub for sub in ("/bin", "/fonts", "/resources", "/data/resources", "/etc/init.d")] + ["/etc/init.d", "/usr/lib/fonts"]
    listed = shell("find %s -type f -exec ls -ln {} + 2>/dev/null" % " ".join(folders))
    chosen, total = {}, 0
    for line in listed.splitlines():
        found = re.match(r"\S+\s+\d+\s+\d+\s+\d+\s+(\d+)\s.*?(/.*)$", line)
        if found and found[2] != path and not PRIVATE.search(found[2]) and total + int(found[1]) <= MOST:
            total += int(found[1])
            chosen.setdefault(os.path.dirname(found[2]), []).append(os.path.basename(found[2]))
    own = [word.encode() for word in shell("cat /sys/class/net/wlan0/address; sed -n 's/^Serial.*: *//p' /proc/cpuinfo").split()
           if len(word) >= 8 and word.strip("0:")]
    own += [word.replace(b":", b"") for word in own if b":" in word]
    files = {}
    for folder, names in sorted(chosen.items()):
        for name, data in device.read_folder(folder, names).items():
            if not any(word in data.lower() for word in own):
                files[folder + "/" + name] = data
    return files


def firmware_version():
    release = shell("cat /oem/etc/os-release /etc/os-release 2>/dev/null")
    found = re.search(r"CLEARGRASS_VERSION=\"?([^\s\"]+)", release)
    return found.group(1) if found else None


def find_program(usual):
    """Where this firmware keeps its main program: the running one, the usual place, a file of that name,
    or else the largest program file in its folders."""
    listed = shell("for p in $(pidof %s); do readlink /proc/$p/exe; done; ls %s 2>/dev/null; find %s -maxdepth 2 -type f %s "
                   "2>/dev/null" % (" ".join(PROGRAMS), usual, " ".join(PROGRAM_FOLDERS),
                                    "\\( " + " -o ".join("-name '%s*'" % name for name in PROGRAMS) + " \\)"))
    for line in listed.splitlines():
        if line.startswith("/") and not line.endswith("(deleted)"):
            return line.strip()
    sizes = shell("for f in %s; do [ -f \"$f\" ] && [ -x \"$f\" ] && echo \"$(wc -c < \"$f\") $f\"; done"
                  % " ".join(folder + "/*" for folder in PROGRAM_FOLDERS))
    files = [line.split(" ", 1) for line in sizes.splitlines() if line.split(" ", 1)[0].isdigit()]
    return max(files, key=lambda f: int(f[0]))[1].strip() if files else None


def launch_scripts(usual, program):
    """The firmware's scripts that start the program, the usual watchdog first."""
    name = os.path.basename(program) if program else PROGRAMS[0]
    folders = list(PROGRAM_FOLDERS) + ([os.path.dirname(program)] if program else [])
    listed = shell("for f in %s %s /etc/init.d/*; do [ -f \"$f\" ] && [ ! -L \"$f\" ] && grep -q '%s' \"$f\" "
                   "&& echo \"$f $(readlink -f \"$f\")\"; done" % (usual, " ".join(folder + "/*.sh" for folder in folders), name))
    found, seen = [], set()
    for line in listed.splitlines():
        path, _, real = line.strip().partition(" ")
        # /qingping is a link to /oem: the same file is listed under both
        if path.startswith("/") and (real or path) not in seen:
            seen.add(real or path)
            found.append(path)
    return found


def known_launch(script, known):
    """Is the watchdog one install.py accepts, with or without our line in it?"""
    if script is None:
        return False
    factory = script.replace(known["our_launch"].encode(), known["launch"].encode())
    return hashlib.sha256(factory).hexdigest() in known["watchdogs"]


def launch_note(script, known):
    if b"/data/mods/run.sh" in script:
        return "доработки стоят"
    if known["launch"].encode() in script:
        return "строка запуска обычная"
    return "строка запуска другая"


def run():
    with open(MANIFEST, encoding="utf-8") as f:
        known = json.load(f)
    version = firmware_version()
    print("Прошивка прибора: %s. Ищу программу и сравниваю, это около минуты..." % (version or "не определена"))
    path = find_program(known["program"])
    app = device.read_device(path) if path else None
    supported = app is not None and hashlib.sha256(app).hexdigest() in (known["sha256"], *known.get("also", []))
    lines = ["Отчёт о прошивке для доработок CGS2", "прошивка прибора: " + (version or "не определена"),
             "доработки сделаны для: " + known["version"], ""]
    if app is None:
        lines.append("программа: не найдена" + (" (%s не читается)" % path if path else ""))
    else:
        lines.append("программа: %s, %d байт, sha256 %s" % (path, len(app), hashlib.sha256(app).hexdigest()))
    scripts = {}
    for script in launch_scripts(known["watchdog"], path):
        data = device.read_device(script)
        if data is not None:
            scripts[script] = data
            lines.append("файл запуска: %s, sha256 %s, %s" % (script, digest(data), launch_note(data, known)))
    if not scripts:
        lines.append("файл запуска: не найден")

    same = False
    if app is not None:
        try:
            body, same = compare(app, known)
        except Exception as error:  # an unfamiliar program: say what failed instead of stopping
            body = ["сравнить не удалось, программа устроена иначе: %s" % error]
        lines += [""] + body
    lines.append("")
    if app is None:
        lines.append("ИТОГ: программа прибора не найдена, сравнивать нечего.")
    elif supported and known_launch(scripts.get(known["watchdog"]), known):
        lines.append("ИТОГ: это та прошивка, для которой сделаны доработки, их ставит install.bat.")
    elif supported:
        lines.append("ИТОГ: программа та же, но файл запуска другой: установщик пока такой не принимает.")
    elif same:
        lines.append("ИТОГ: всё, что меняют доработки, совпадает, но установщик пока работает только с %s."
                     % known["version"])
    else:
        lines.append("ИТОГ: есть отличия, доработки на эту прошивку пока не ставятся.")
    text = "\n".join(lines) + "\n"

    system = about(path)
    target = os.path.join(device.ROOT, "report-cgs2_%s.zip" % re.sub(r"[^0-9A-Za-z._-]", "_", version or "unknown"))
    parts = ["отчёт", "сведения о системе"] + (["файлы запуска"] if scripts else [])
    with zipfile.ZipFile(target, "w", zipfile.ZIP_DEFLATED) as archive:
        archive.writestr("report.txt", text)
        archive.writestr("system.txt", system)
        for script, data in scripts.items():
            archive.writestr(script.lstrip("/"), data)
        if app is not None and not supported:
            archive.writestr("files" + path, app)
            print("Прошивка незнакомая, забираю заводские файлы: экраны, шрифты, звуки. Это около минуты...")
            extra = factory_files(path)
            for name, data in extra.items():
                archive.writestr("files" + name, data)
            parts.append("программа прибора и ещё %d заводских файлов" % len(extra))
    print(text)
    print("На приборе ничего не менялось. Готов файл " + target)
    print("В нём %s; паролей, настроек и адреса прибора в нём нет." % ", ".join(parts))
