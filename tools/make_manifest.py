"""Writes mods/firmware.json, what the report compares another firmware with: the supported program's files and
the places in its code that native/lib.rs changes. Run it again after changing those places.

    python tools/make_manifest.py QingSnow2App
"""
import hashlib
import json
import os
import re
import sys

MODS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods")
sys.path.insert(0, MODS)
import install  # noqa: E402
import report  # noqa: E402


def points(program):
    """Each address that lib.rs checks: an import stub by its name, or a function, offset and fingerprint."""
    with open(os.path.join(MODS, "..", "native", "lib.rs"), encoding="utf-8") as f:
        source = f.read()
    constants = {m.group(1): int(m.group(2), 16) for m in re.finditer(r"const (\w+): usize = (0x[0-9a-f]+);", source)}
    table = re.search(r"const EXPECTED[^=]*= \[(.*?)\];", source, re.S).group(1)
    stubs = {address: name for name, address in program.stubs.items()}
    out = []
    for key in re.findall(r"\((\w+), 0x", table):
        address = constants[key]
        if address in stubs:
            out.append({"key": key, "import": stubs[address]})
        else:
            name, offset = program.function_at(address)
            out.append({"key": key, "function": name, "offset": offset, "print": program.fingerprint(name)})
    return out


def main():
    if len(sys.argv) != 2:
        raise SystemExit(__doc__)
    with open(sys.argv[1], "rb") as f:
        app = f.read()
    if hashlib.sha256(app).hexdigest() != install.APP_SHA256:
        raise SystemExit("this is not the program of %s that install.py is made for" % install.FIRMWARE)
    program = report.Program(app)
    files = program.resources()
    manifest = {"version": install.SUPPORTED, "size": len(app), "sha256": install.APP_SHA256,
                "also": [digest for digest in install.PROGRAMS if digest != install.APP_SHA256],
                "program": install.APP, "watchdog": install.WATCHDOG, "watchdogs": list(install.WATCHDOG_SHA256),
                "launch": install.FACTORY_LINE, "our_launch": install.OUR_LINE,
                "files": {path: report.digest(files[path]) for path in sorted(files)}, "points": points(program)}
    with open(report.MANIFEST, "w", encoding="utf-8", newline="\n") as f:
        json.dump(manifest, f, ensure_ascii=False, indent=0)
        f.write("\n")
    print("files: %d, points: %d" % (len(manifest["files"]), len(manifest["points"])))


if __name__ == "__main__":
    main()
