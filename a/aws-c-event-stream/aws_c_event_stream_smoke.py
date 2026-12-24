#!/usr/bin/env python3
"""Smoke-test the installed aws-c-event-stream wheel.

Usage: python aws_c_event_stream_smoke.py <expected-version>
  e.g. python aws_c_event_stream_smoke.py 0.2.15
"""
import ctypes
import sys
from importlib.metadata import version
from pathlib import Path

import aws_c_event_stream

expected = sys.argv[1]
installed = version("aws-c-event-stream")
assert installed == expected, f"version mismatch: installed={installed!r}, expected={expected!r}"
assert aws_c_event_stream.__version__ == installed, \
    f"__version__ mismatch: {aws_c_event_stream.__version__!r} != {installed!r}"

origin = Path(aws_c_event_stream.__file__).resolve()
assert "site-packages" in origin.parts, f"unexpected install path: {origin}"

# Verify the shared library is present inside the wheel's package directory
so_files = sorted(origin.parent.glob("libaws-c-event-stream.so*"))
assert so_files, f"libaws-c-event-stream.so* not found under {origin.parent}"

# Load it: its dependencies (aws-c-io, aws-c-cal, aws-c-common, aws-checksums,
# s2n) must resolve from the same directory
ctypes.CDLL(str(so_files[0]))

print(f"aws-c-event-stream installed wheel version: {installed}")
print(f"  location : {origin.parent}")
print(f"  .so files: {[f.name for f in so_files]}")
print(f"  loaded   : {so_files[0].name}")
