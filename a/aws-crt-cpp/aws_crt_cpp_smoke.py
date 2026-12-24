#!/usr/bin/env python3
"""Smoke-test the installed aws-crt-cpp wheel.

Usage: python aws_crt_cpp_smoke.py <expected-version>
  e.g. python aws_crt_cpp_smoke.py 0.18.16
"""
import ctypes
import sys
from importlib.metadata import version
from pathlib import Path

import aws_crt_cpp

expected = sys.argv[1]
installed = version("aws-crt-cpp")
assert installed == expected, f"version mismatch: installed={installed!r}, expected={expected!r}"
assert aws_crt_cpp.__version__ == installed, \
    f"__version__ mismatch: {aws_crt_cpp.__version__!r} != {installed!r}"

origin = Path(aws_crt_cpp.__file__).resolve()
assert "site-packages" in origin.parts, f"unexpected install path: {origin}"

# Verify the shared libraries are present inside the wheel's package directory
so_files = sorted(origin.parent.glob("libaws-crt-cpp.so*"))
assert so_files, f"libaws-crt-cpp.so* not found under {origin.parent}"

# dlopen the main library: this resolves every bundled aws-c-* dependency and
# proves the wheel's RPATH/grafted libraries work, not just that files exist.
lib = ctypes.CDLL(str(origin.parent / "libaws-crt-cpp.so"))

print(f"aws-crt-cpp installed wheel version: {installed}")
print(f"  location : {origin.parent}")
print(f"  loaded   : {lib._name}")
print(f"  libraries: {sorted(f.name for f in origin.parent.glob('lib*.so*') if f.is_file() and not f.is_symlink())}")
