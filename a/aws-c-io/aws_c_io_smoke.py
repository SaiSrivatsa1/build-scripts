#!/usr/bin/env python3
"""Smoke-test the installed aws-c-io wheel.

Usage: python aws_c_io_smoke.py <expected-version>
  e.g. python aws_c_io_smoke.py 1.0.0
"""
import ctypes
import sys
from importlib.metadata import version
from pathlib import Path

import aws_c_io

expected = sys.argv[1]
installed = version("aws-c-io")
assert installed == expected, f"version mismatch: installed={installed!r}, expected={expected!r}"
assert aws_c_io.__version__ == installed, \
    f"__version__ mismatch: {aws_c_io.__version__!r} != {installed!r}"

origin = Path(aws_c_io.__file__).resolve()
assert "site-packages" in origin.parts, f"unexpected install path: {origin}"
pkg_dir = origin.parent

# All bundled libraries must be present inside the wheel.
for name in ("io", "cal", "common", "s2n"):
    assert list(pkg_dir.glob(f"lib*{name}.so*")), f"lib*{name}.so* not found under {pkg_dir}"

# dlopen: dependencies must resolve from inside the wheel (RPATH=$ORIGIN).
common = ctypes.CDLL(str(pkg_dir / "libaws-c-common.so"))
io = ctypes.CDLL(str(pkg_dir / "libaws-c-io.so"))

# Real call into the library: init (also initialises aws-c-cal), TLS feature
# query (s2n backend), then clean up.
common.aws_default_allocator.restype = ctypes.c_void_p
io.aws_io_library_init.argtypes = [ctypes.c_void_p]
io.aws_tls_is_alpn_available.restype = ctypes.c_bool

io.aws_io_library_init(common.aws_default_allocator())
try:
    assert io.aws_tls_is_alpn_available() is True, "ALPN should be available with s2n"
finally:
    io.aws_io_library_clean_up()

print(f"aws-c-io installed wheel version: {installed}")
print(f"  location : {pkg_dir}")
