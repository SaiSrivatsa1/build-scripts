"""Installed version-only wrapper plus genuine ICU version/Unicode C APIs."""
from importlib.metadata import version
from pathlib import Path
import ctypes
import json
import sys
import icu

expected = sys.argv[1]
output = Path(sys.argv[2]).resolve()
origin = Path(icu.__file__).resolve()
assert sys.prefix != sys.base_prefix and origin.is_relative_to(Path(sys.prefix).resolve())
assert 'site-packages' in origin.parts
assert icu.__version__ == version('icu') == expected
assert not [name for name in vars(icu) if not name.startswith('__')]
assert (origin.parent/'include/unicode/utypes.h').is_file()
major = expected.split('.')[0]
libdir = next(p for p in (origin.parent/'lib', origin.parent/'lib64') if (p/('libicuuc.so.'+major)).exists())
data = ctypes.CDLL(str(libdir/('libicudata.so.'+major)), mode=ctypes.RTLD_GLOBAL)
lib = ctypes.CDLL(str(libdir/('libicuuc.so.'+major)))
getversion = getattr(lib, 'u_getVersion_'+major)
getversion.argtypes = [ctypes.POINTER(ctypes.c_uint8)]
getversion.restype = None
v = (ctypes.c_uint8*4)();getversion(v)
assert tuple(v)[:2] == tuple(map(int, expected.split('.')))
convert = getattr(lib, 'u_strFromUTF8_'+major)
convert.argtypes = [ctypes.POINTER(ctypes.c_uint16), ctypes.c_int32, ctypes.POINTER(ctypes.c_int32), ctypes.c_char_p, ctypes.c_int32, ctypes.POINTER(ctypes.c_int32)]
convert.restype = ctypes.POINTER(ctypes.c_uint16)
text = 'ICU-Ω';encoded = text.encode('utf-8');buf = (ctypes.c_uint16*32)();length = ctypes.c_int32();error = ctypes.c_int32()
convert(buf, len(buf), ctypes.byref(length), encoded, len(encoded), ctypes.byref(error))
assert error.value <= 0 and list(buf)[:length.value] == list(map(ord, text))
receipt = dict(passed=True, package='icu', version=expected, python=sys.version, origin=str(origin),
               source_commit=(output/'native-tests/source-commit.txt').read_text().strip(),
               tests=2, skipped=0, commands=[dict(argv=['ctypes:u_getVersion,u_strFromUTF8'], exit_code=0)],
               scope='Installed native version and UTF-8 conversion checks; full make-check evidence is separate.')
(output/'installed-tests').mkdir(parents=True, exist_ok=True)
(output/'installed-tests/receipt.json').write_text(json.dumps(receipt, indent=2)+'\n')
print('ICU installed native version and Unicode API checks passed:', expected)
