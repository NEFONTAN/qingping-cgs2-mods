"""Builds mods/libqpmods.so from lib.rs.

Needs rustc with the target: rustup target add aarch64-unknown-linux-musl
"""
import os
import subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "..", "mods", "libqpmods.so")

subprocess.run(["rustc", "--edition", "2021", "--crate-type", "cdylib", "--crate-name", "qpmods",
                "--target", "aarch64-unknown-linux-musl", "-C", "target-feature=-crt-static",
                "-C", "linker=rust-lld", "-C", "panic=abort", "-C", "opt-level=s", "-C", "strip=symbols",
                "--remap-path-prefix", HERE + "=.", os.path.join(HERE, "lib.rs"), "-o", OUT], check=True)
print("built", os.path.getsize(OUT), "bytes")
