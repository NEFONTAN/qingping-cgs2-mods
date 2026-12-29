"""Makes a release of the add-on for the device's own update: an archive signed with the releases' key.

    python tools/release.py keygen <private key file>      once: a new key, its public half goes to native/
    python tools/release.py pack <private key file> <dir>  build.py first: <dir>/addon.tar.gz, .sig, addon.txt

The private key never goes into the repository. Lose it, and devices have to be updated from a computer once.
"""
import gzip
import hashlib
import io
import json
import os
import secrets
import sys
import tarfile

HERE = os.path.dirname(os.path.abspath(__file__))
MODS = os.path.join(HERE, "..", "mods")
PUBLIC = os.path.join(HERE, "..", "native", "release_key.hex")
# what an update brings; run.sh is not among them: the launcher changes only by an install from a computer
FILES = ["qpbuild", "libqpmods.so", "qpmeter", "qpclap", "translations.tsv",
         "device/battery.sh", "device/radio.sh", "device/update.sh", "device/clap.sh"]
FOLDERS = ["patches", "qml/Mods"]
DIGEST_INFO = bytes.fromhex("3031300d060960864801650304020105000420")  # SHA-256, PKCS#1 v1.5


def probably_prime(n, rounds=40):
    if any(n % p == 0 for p in (3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37)):
        return False
    d, r = n - 1, 0
    while d % 2 == 0:
        d, r = d // 2, r + 1
    for _ in range(rounds):
        x = pow(secrets.randbelow(n - 3) + 2, d, n)
        if x in (1, n - 1):
            continue
        for _ in range(r - 1):
            x = x * x % n
            if x == n - 1:
                break
        else:
            return False
    return True


def prime():
    while True:
        n = secrets.randbits(1024) | 3 << 1022 | 1
        if n % 65537 != 1 and probably_prime(n):
            return n


def keygen(path):
    if os.path.exists(path):
        raise SystemExit("%s already exists, not replaced" % path)
    p, q = prime(), prime()
    n, d = p * q, pow(65537, -1, (p - 1) * (q - 1))
    with open(path, "x", encoding="utf-8") as f:
        json.dump({"n": "%x" % n, "d": "%x" % d}, f)
    with open(PUBLIC, "w", encoding="utf-8", newline="\n") as f:
        f.write("%0512x\n" % n)
    print("key written, public half in native/release_key.hex: rebuild (native/build.py)")


def sign(key, data):
    n, d = int(key["n"], 16), int(key["d"], 16)
    size = (n.bit_length() + 7) // 8
    tail = b"\0" + DIGEST_INFO + hashlib.sha256(data).digest()
    padded = b"\0\x01" + b"\xff" * (size - 2 - len(tail)) + tail
    return pow(int.from_bytes(padded, "big"), d, n).to_bytes(size, "big")


def manifest():
    with open(os.path.join(MODS, "VERSION"), encoding="utf-8") as f:
        version = f.read().strip()
    with open(os.path.join(MODS, "firmware.json"), encoding="utf-8") as f:
        firmware = json.load(f)
    programs = [firmware["sha256"], *firmware.get("also", [])]  # update.sh looks for its own among these lines
    return "version=%s\n" % version + "".join("firmware=%s\n" % digest for digest in programs)


def add(tar, name, data):
    info = tarfile.TarInfo(name)
    info.size, info.mode = len(data), 0o755
    tar.addfile(info, io.BytesIO(data))


def pack(key_file, out):
    with open(key_file, encoding="utf-8") as f:
        key = json.load(f)
    with open(PUBLIC, encoding="utf-8") as f:
        if int(f.read(), 16) != int(key["n"], 16):
            raise SystemExit("this is not the key native/release_key.hex belongs to")
    text = manifest()
    paths = FILES + [folder + "/" + name for folder in FOLDERS for name in sorted(os.listdir(os.path.join(MODS, folder)))]
    raw = io.BytesIO()
    with tarfile.open(fileobj=raw, mode="w", format=tarfile.USTAR_FORMAT) as tar:
        add(tar, "addon.txt", text.encode())
        for path in paths:
            with open(os.path.join(MODS, path), "rb") as f:
                data = f.read()
            if path.endswith((".sh", ".qml", ".patch", ".tsv")):
                data = data.replace(b"\r\n", b"\n")
            add(tar, os.path.basename(path) if path.startswith("device/") else path, data)
    archive = gzip.compress(raw.getvalue(), 9, mtime=0)
    os.makedirs(out, exist_ok=True)
    for name, data in (("addon.tar.gz", archive), ("addon.sig", sign(key, archive)), ("addon.txt", text.encode())):
        with open(os.path.join(out, name), "wb") as f:
            f.write(data)
    print("release %s: %d files, %d KB" % (text.split()[0][8:], len(paths) + 1, len(archive) // 1024))


if __name__ == "__main__":
    if len(sys.argv) == 3 and sys.argv[1] == "keygen":
        keygen(sys.argv[2])
    elif len(sys.argv) == 4 and sys.argv[1] == "pack":
        pack(sys.argv[2], sys.argv[3])
    else:
        raise SystemExit(__doc__)
