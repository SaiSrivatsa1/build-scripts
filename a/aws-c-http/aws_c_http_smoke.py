#!/usr/bin/env python3
"""Smoke-test the installed aws-c-http wheel.

Usage: python aws_c_http_smoke.py <expected-version>
  e.g. python aws_c_http_smoke.py 0.6.25
"""
import ctypes
import sys
from importlib.metadata import version
from pathlib import Path

import aws_c_http

expected = sys.argv[1]
installed = version("aws-c-http")
assert installed == expected, f"version mismatch: installed={installed!r}, expected={expected!r}"
assert aws_c_http.__version__ == installed, \
    f"__version__ mismatch: {aws_c_http.__version__!r} != {installed!r}"

origin = Path(aws_c_http.__file__).resolve()
assert "site-packages" in origin.parts, f"unexpected install path: {origin}"
pkg_dir = origin.parent

# All bundled libraries must be present inside the wheel.
for name in ("http", "io", "compression", "cal", "common", "s2n"):
    assert list(pkg_dir.glob(f"lib*{name}.so*")), f"lib*{name}.so* not found under {pkg_dir}"

# dlopen: dependencies must resolve from inside the wheel (RPATH=$ORIGIN).
common = ctypes.CDLL(str(pkg_dir / "libaws-c-common.so"))
http = ctypes.CDLL(str(pkg_dir / "libaws-c-http.so"))

# Real call into the library: init (pulls in io + compression), status text
# lookup, clean up.
common.aws_default_allocator.restype = ctypes.c_void_p
http.aws_http_library_init.argtypes = [ctypes.c_void_p]
http.aws_http_status_text.restype = ctypes.c_char_p
http.aws_http_status_text.argtypes = [ctypes.c_int]

http.aws_http_library_init(common.aws_default_allocator())
try:
    assert http.aws_http_status_text(200) == b"OK", "status 200 text wrong"
    assert http.aws_http_status_text(404) == b"Not Found", "status 404 text wrong"
finally:
    http.aws_http_library_clean_up()

print(f"aws-c-http installed wheel version: {installed}")
print(f"  location : {pkg_dir}")
