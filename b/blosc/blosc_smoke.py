#!/usr/bin/env python3
"""Smoke-test the installed blosc (c-blosc) wheel.

Usage: python blosc_smoke.py <expected-version>
  e.g. python blosc_smoke.py 1.21.3
"""
import sys
from importlib.metadata import version
from pathlib import Path

import blosc

expected = sys.argv[1]
installed = version("blosc")
assert installed == expected, f"version mismatch: installed={installed!r}, expected={expected!r}"
assert blosc.__version__ == installed, \
    f"__version__ mismatch: {blosc.__version__!r} != {installed!r}"

origin = Path(blosc.__file__).resolve()
assert "site-packages" in origin.parts, f"unexpected install path: {origin}"

# Verify the shared library is present inside the wheel's package directory
so_files = list(origin.parent.glob("libblosc.so*"))
assert so_files, f"libblosc.so* not found under {origin.parent}"

print(f"blosc installed wheel version: {installed}")
print(f"  location : {origin.parent}")
print(f"  .so files: {[f.name for f in so_files]}")
