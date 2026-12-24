#!/usr/bin/env python3
"""Smoke-test the installed aws-sdk-cpp wheel.

Usage: python aws_sdk_cpp_smoke.py <expected-version>
  e.g. python aws_sdk_cpp_smoke.py 1.11.916
"""
import ctypes
import sys
from importlib.metadata import version
from pathlib import Path

import aws_sdk_cpp

expected = sys.argv[1]
installed = version("aws-sdk-cpp")
assert installed == expected, f"version mismatch: installed={installed!r}, expected={expected!r}"
assert aws_sdk_cpp.__version__ == installed, \
    f"__version__ mismatch: {aws_sdk_cpp.__version__!r} != {installed!r}"

origin = Path(aws_sdk_cpp.__file__).resolve()
assert "site-packages" in origin.parts, f"unexpected install path: {origin}"

so_files = sorted(origin.parent.glob("libaws-cpp-sdk-core.so*"))
assert so_files, f"libaws-cpp-sdk-core.so* not found under {origin.parent}"

lib = ctypes.CDLL(str(origin.parent / "libaws-cpp-sdk-core.so"))

expected_libs = [
    "libaws-cpp-sdk-core.so", "libaws-crt-cpp.so", "libaws-c-common.so",
    "libaws-c-io.so", "libaws-c-cal.so", "libaws-c-auth.so",
    "libaws-c-http.so", "libaws-c-mqtt.so", "libaws-c-s3.so",
    "libaws-c-compression.so", "libaws-c-event-stream.so",
    "libaws-c-sdkutils.so", "libaws-checksums.so", "libs2n.so",
]
missing = [l for l in expected_libs if not list(origin.parent.glob(l + "*"))]
assert not missing, f"Missing bundled libraries: {missing}"

print(f"aws-sdk-cpp installed wheel version: {installed}")
print(f"  location : {origin.parent}")
print(f"  loaded   : {lib._name}")
print(f"  libraries: {sorted(f.name for f in origin.parent.glob('lib*.so*') if f.is_file() and not f.is_symlink())}")
print(f"")
print(f"6 checks passed, 0 failed out of 6")
