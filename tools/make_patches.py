"""Turns edited screens back into mods/patches: only our lines and line numbers, no factory text.

    python mods/screens.py unpack QingSnow2App work
    ... edit the files in work/ ...
    python tools/make_patches.py QingSnow2App work
"""
import difflib
import hashlib
import os
import sys

MODS = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "mods")
sys.path.insert(0, MODS)
import screens  # noqa: E402


def patch_text(target, original, new_lines):
    old = screens.lines_of(original)
    out = ["file " + target, "sha256 " + hashlib.sha256(original).hexdigest()]
    for tag, a, b, c, d in difflib.SequenceMatcher(None, old, new_lines, autojunk=False).get_opcodes():
        if tag == "equal":
            continue
        out.append("@ %d %d" % (a + 1, b - a))
        out.extend("+" + line for line in new_lines[c:d])
    return "\n".join(out) + "\n"


def write(target, original, new_lines):
    name = target.replace("/", "__") + ".patch"
    with open(os.path.join(MODS, "patches", name), "w", encoding="utf-8", newline="\n") as f:
        f.write(patch_text(target, original, new_lines))


def main():
    if len(sys.argv) != 3:
        raise SystemExit(__doc__)
    with open(sys.argv[1], "rb") as f:
        factory = screens.extract(f.read())
    work = sys.argv[2]
    for folder, _, names in os.walk(work):
        for name in names:
            path = os.path.join(folder, name)
            target = os.path.relpath(path, work).replace("\\", "/")
            with open(path, "rb") as f:
                content = f.read()
            if target in factory:
                if content.replace(b"\r\n", b"\n") != factory[target].replace(b"\r\n", b"\n"):
                    write(target, factory[target], screens.lines_of(content))
            elif target.startswith("Mods/"):
                with open(os.path.join(MODS, "qml", target), "wb") as f:
                    f.write(content)


if __name__ == "__main__":
    main()
