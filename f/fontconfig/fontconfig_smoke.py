#!/usr/bin/env python3
"""Check the installed version-only fontconfig module, without Python bindings."""
from importlib.metadata import version
from pathlib import Path
import sys

import fontconfig

origin = Path(fontconfig.__file__).resolve()
assert "site-packages" in origin.parts, origin
assert fontconfig.__version__ == version("fontconfig") == sys.argv[1]
assert not [name for name in vars(fontconfig) if not name.startswith("__")]
assert any(origin.parent.glob("lib*/libfontconfig.so*")), "Native fontconfig library missing"
assert (origin.parent / "include/fontconfig/fontconfig.h").is_file()
print("fontconfig installed wheel version:", fontconfig.__version__)
