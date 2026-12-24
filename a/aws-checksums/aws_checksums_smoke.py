#!/usr/bin/env python3
"""Smoke-test the installed aws-checksums wheel.

Usage: python aws_checksums_smoke.py <expected-version>
  e.g. python aws_checksums_smoke.py 0.1.13
"""
import sys
from importlib.metadata import version
from pathlib import Path

import aws_checksums

expected = sys.argv[1]
installed = version("aws-checksums")
assert installed == expected, f"version mismatch: installed={installed!r}, expected={expected!r}"
assert aws_checksums.__version__ == installed, \
    f"__version__ mismatch: {aws_checksums.__version__!r} != {installed!r}"

origin = Path(aws_checksums.__file__).resolve()
assert "site-packages" in origin.parts, f"unexpected install path: {origin}"

# Verify the shared library is present inside the wheel's package directory
so_files = list(origin.parent.glob("libaws-checksums.so*"))
assert so_files, f"libaws-checksums.so* not found under {origin.parent}"

print(f"aws-checksums installed wheel version: {installed}")
print(f"  location : {origin.parent}")
print(f"  .so files: {[f.name for f in so_files]}")
