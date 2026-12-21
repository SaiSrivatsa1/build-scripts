#!/usr/bin/env python3
"""Smoke-test the installed aws-c-compression wheel.

Usage: python aws_c_compression_smoke.py <expected-version>
  e.g. python aws_c_compression_smoke.py 0.2.16
"""
import sys
from importlib.metadata import version
from pathlib import Path

import aws_c_compression

expected = sys.argv[1]
installed = version("aws-c-compression")
assert installed == expected, f"version mismatch: installed={installed!r}, expected={expected!r}"
assert aws_c_compression.__version__ == installed, \
    f"__version__ mismatch: {aws_c_compression.__version__!r} != {installed!r}"

origin = Path(aws_c_compression.__file__).resolve()
assert "site-packages" in origin.parts, f"unexpected install path: {origin}"

# Verify the shared library is present inside the wheel's package directory
so_files = list(origin.parent.glob("libaws-c-compression.so*"))
assert so_files, f"libaws-c-compression.so* not found under {origin.parent}"

print(f"aws-c-compression installed wheel version: {installed}")
print(f"  location : {origin.parent}")
print(f"  .so files: {[f.name for f in so_files]}")
