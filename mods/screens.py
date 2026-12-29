"""Builds the screens pack from the program on your own device: factory screens + our edits + Russian texts.

    python screens.py unpack <QingSnow2App> <dir>    the edited screens as files (to change them)
    python screens.py pack <QingSnow2App> <file>     the pack the add-on loads
"""
import hashlib
import os
import struct
import sys
import time
import zlib

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import translations  # noqa: E402

# Qt resource tables with the screens inside QingSnow2App 4.5.6_0182 and _0175: file offsets of (tree, names, data), version
BUNDLES = [(0x228910, 0x22A254, 0x22C65E, 3), (0x3A9BC1, 0x3A9AF1, 0x3A9C87, 3)]
# 4.5.6_0181 is another build: the program's size -> its tables
OTHER_BUILDS = {5995864: [(0x22F768, 0x2310AC, 0x2334B6, 3), (0x3B6248, 0x3B6144, 0x3B633A, 3)]}
DIRECTORY, COMPRESSED = 0x02, 0x01


def extract(app, bundles=None):
    """resource path -> bytes, from the program file."""
    files = {}
    for tree, names, data, version in bundles or OTHER_BUILDS.get(len(app), BUNDLES):
        step = 22 if version >= 2 else 14

        def name(node):
            at = names + struct.unpack_from(">I", app, tree + node * step)[0]
            length = struct.unpack_from(">H", app, at)[0]
            return app[at + 6:at + 6 + 2 * length].decode("utf-16-be")

        def walk(node, path):
            at = tree + node * step
            flags = struct.unpack_from(">H", app, at + 4)[0]
            if flags & DIRECTORY:
                count, first = struct.unpack_from(">II", app, at + 6)
                for child in range(first, first + count):
                    walk(child, path + [name(child)])
                return
            start = data + struct.unpack_from(">I", app, at + 10)[0]
            size = struct.unpack_from(">I", app, start)[0]
            raw = app[start + 4:start + 4 + size]
            files["/".join(path)] = zlib.decompress(raw[4:]) if flags & COMPRESSED else raw

        walk(0, [])
    return files


def read_patch(path):
    """-> (resource path, sha256 of the factory file, [(first line, lines removed, new lines)])."""
    with open(path, encoding="utf-8", newline="\n") as f:
        lines = f.read().split("\n")
    target, digest, hunks = lines[0][5:], lines[1][7:], []
    for line in lines[2:]:
        if line.startswith("@ "):
            first, count = line[2:].split()
            hunks.append((int(first), int(count), []))
        elif line.startswith("+"):
            hunks[-1][2].append(line[1:])
    return target, digest, hunks


def lines_of(blob):
    return blob.decode("utf-8").replace("\r\n", "\n").split("\n")


def edited(factory):
    """resource path -> new content, for every screen we change or add."""
    out = {}
    folder = os.path.join(HERE, "patches")
    # a screen that differs between firmwares has a patch for each: the one made for this factory file is used
    patches = {}
    for entry in sorted(os.listdir(folder)):
        target, digest, hunks = read_patch(os.path.join(folder, entry))
        patches.setdefault(target, {})[digest] = hunks
    for target, versions in patches.items():
        original = factory[target]
        hunks = versions.get(hashlib.sha256(original).hexdigest())
        if hunks is None:
            raise SystemExit("%s differs from the expected firmware, nothing done" % target)
        lines = lines_of(original)
        for first, count, new in reversed(hunks):
            lines[first - 1:first - 1 + count] = new
        out[target] = "\n".join(lines).encode("utf-8")
    folder = os.path.join(HERE, "qml", "Mods")
    for entry in sorted(os.listdir(folder)):
        with open(os.path.join(folder, entry), "rb") as f:
            out["Mods/" + entry] = f.read().replace(b"\r\n", b"\n")
    return out


def qt_hash(name):
    h = 0
    for c in name:
        h = (h << 4) + ord(c)
        h ^= (h & 0xF0000000) >> 23
        h &= 0x0FFFFFFF
    return h


def rcc(files):
    """Qt resource format, version 2: (tree, names, data)."""
    root = {}
    for path, content in files.items():
        node = root
        parts = path.split("/")
        for part in parts[:-1]:
            node = node.setdefault(part, {})
        node[parts[-1]] = content
    names, data, name_at = bytearray(), bytearray(), {}

    def name_offset(name):
        if name not in name_at:
            name_at[name] = len(names)
            names.extend(struct.pack(">HI", len(name), qt_hash(name)) + name.encode("utf-16-be"))
        return name_at[name]

    modified = int(time.time() * 1000)
    order, entries, index = [("", root)], [], 0
    while index < len(order):
        name, value = order[index]
        if isinstance(value, dict):
            children = sorted(value.items(), key=lambda kv: (qt_hash(kv[0]), kv[0]))
            entries.append(struct.pack(">IHIIQ", name_offset(name), DIRECTORY, len(children), len(order), modified))
            order.extend(children)
        else:
            entries.append(struct.pack(">IHHHIQ", name_offset(name), 0, 0, 1, len(data), modified))
            data.extend(struct.pack(">I", len(value)) + value)
        index += 1
    return b"".join(entries), bytes(names), bytes(data)


def pack(app):
    factory = extract(app)
    files = edited(factory)
    files["LANG_RU.qm"] = translations.merge(factory["LANG_RU.qm"])[0]
    tree, names, data = rcc(files)
    mark = b"QPM2" if len(app) in OTHER_BUILDS else b"QPM1"  # a pack fits only the build it was made from
    return mark + struct.pack("<III", len(tree), len(names), len(data)) + tree + names + data


def main():
    if len(sys.argv) != 4 or sys.argv[1] not in ("pack", "unpack"):
        raise SystemExit(__doc__)
    with open(sys.argv[2], "rb") as f:
        app = f.read()
    if sys.argv[1] == "pack":
        with open(sys.argv[3], "wb") as f:
            f.write(pack(app))
        return
    for path, content in edited(extract(app)).items():
        target = os.path.join(sys.argv[3], path)
        os.makedirs(os.path.dirname(target), exist_ok=True)
        with open(target, "wb") as f:
            f.write(content)


if __name__ == "__main__":
    main()
