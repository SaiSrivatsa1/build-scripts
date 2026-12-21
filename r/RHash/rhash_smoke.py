#!/usr/bin/env python3
"""Smoke-test the installed rhash_rhash wheel.

Usage: python rhash_smoke.py <expected-version>
  e.g. python rhash_smoke.py 1.4.3
"""
import sys
from importlib.metadata import version
from pathlib import Path

import rhash

expected = sys.argv[1]
installed = version("rhash_rhash")
assert installed == expected, \
    f"version mismatch: installed={installed!r}, expected={expected!r}"

# Verify the SWIG extension module loaded
assert hasattr(rhash, "_rhash") or hasattr(rhash, "RHash"), \
    "rhash C extension not loaded correctly"

# Basic functional check — compute SHA256 of a known string
ctx = rhash.RHash(rhash.SHA256)
ctx.update(b"hello")
ctx.finish()
digest = ctx.hex()
expected_sha256 = "2cf24dba5fb0a30e26e83b2ac5b9e29e1b161e5c1fa7425e73043362938b9824"
assert digest == expected_sha256, \
    f"SHA256 mismatch: got {digest!r}, expected {expected_sha256!r}"

origin = Path(rhash.__file__).resolve()
assert "site-packages" in origin.parts, f"unexpected install path: {origin}"

# Verify the SWIG-generated .so is present
so_files = list(origin.parent.glob("_rhash*.so"))
assert so_files, f"_rhash*.so not found under {origin.parent}"

print(f"rhash_rhash installed wheel version: {installed}")
print(f"  location  : {origin.parent}")
print(f"  .so files : {[f.name for f in so_files]}")
print(f"  SHA256('hello') = {digest}")
print(f"")
print(f"4 checks passed, 0 failed out of 4")
