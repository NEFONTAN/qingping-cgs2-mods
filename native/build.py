"""Builds mods/libqpmods.so from lib.rs, mods/qpmeter (the radio's sound meter) from meter.rs,
mods/qpclap (the ear for claps and noise) from clap.rs and mods/qpbuild (the screens builder for the device)
from screens.rs, and writes mods/translations.tsv for it.

Needs rustc with the target: rustup target add aarch64-unknown-linux-musl
"""
import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "mods", "libqpmods.so")

subprocess.run(["rustc", "--edition", "2021", "--crate-type", "cdylib", "--crate-name", "qpmods",
                "--target", "aarch64-unknown-linux-musl", "-C", "target-feature=-crt-static",
                "-C", "linker=rust-lld", "-C", "panic=abort", "-C", "opt-level=s", "-C", "strip=symbols",
                "--remap-path-prefix", HERE + "=.", os.path.join(HERE, "lib.rs"), "-o", OUT], check=True)
print("built", os.path.getsize(OUT), "bytes")

METER = os.path.join(HERE, "..", "mods", "qpmeter")
subprocess.run(["rustc", "--edition", "2021", "--crate-name", "qpmeter", "--target", "aarch64-unknown-linux-musl",
                "-C", "linker=rust-lld", "-C", "panic=abort", "-C", "opt-level=3", "-C", "strip=symbols",
                "--remap-path-prefix", HERE + "=.", os.path.join(HERE, "meter.rs"), "-o", METER], check=True)
print("built", os.path.getsize(METER), "bytes")

CLAP = os.path.join(HERE, "..", "mods", "qpclap")
subprocess.run(["rustc", "--edition", "2021", "--crate-name", "qpclap", "--target", "aarch64-unknown-linux-musl",
                "-C", "linker=rust-lld", "-C", "panic=abort", "-C", "opt-level=3", "-C", "strip=symbols",
                "--remap-path-prefix", HERE + "=.", os.path.join(HERE, "clap.rs"), "-o", CLAP], check=True)
print("built", os.path.getsize(CLAP), "bytes")

BUILDER = os.path.join(HERE, "..", "mods", "qpbuild")
subprocess.run(["rustc", "--edition", "2021", "--crate-name", "qpbuild", "--target", "aarch64-unknown-linux-musl",
                "-C", "linker=rust-lld", "-C", "panic=abort", "-C", "opt-level=3", "-C", "strip=symbols",
                "--remap-path-prefix", HERE + "=.", os.path.join(HERE, "screens.rs"), "-o", BUILDER], check=True)
print("built", os.path.getsize(BUILDER), "bytes")

# our texts for the builder, one a line: context, source, translation
sys.path.insert(0, os.path.join(HERE, "..", "mods"))
import translations  # noqa: E402


def plain(text):
    return text.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n")


with open(os.path.join(HERE, "..", "mods", "translations.tsv"), "w", encoding="utf-8", newline="\n") as f:
    for (context, source), text in translations.RU.items():
        f.write("%s\t%s\t%s\n" % (plain(context), plain(source), plain(text)))
print("wrote translations.tsv,", len(translations.RU), "texts")
