#!/usr/bin/env python3
"""Offline installed-wheel smoke tests, NOT upstream tests or remote transfer tests."""
from pathlib import Path
import hashlib
import importlib.metadata
import json
import sys
import tempfile
import unittest

import hf_xet

VERSION = sys.argv[1]
OUTPUT = Path(sys.argv[2])
assert VERSION == '1.3.2'


class InstalledWheelChecks(unittest.TestCase):
    def test_distribution_version(self):
        self.assertEqual(importlib.metadata.version('hf-xet'), VERSION)
        origin = Path(hf_xet.__file__).resolve()
        self.assertTrue(origin.is_relative_to(Path(sys.prefix).resolve()))
        self.assertIn('site-packages', origin.parts)
        self.assertNotEqual(sys.prefix, sys.base_prefix)

    def test_native_extension_loaded(self):
        native = [Path(m.__file__).resolve() for name, m in list(sys.modules.items())
                  if (name == 'hf_xet' or name.startswith('hf_xet.'))
                  and getattr(m, '__file__', '').endswith('.so')]
        self.assertTrue(native, 'Native extension was not imported')
        for path in native:
            self.assertTrue(path.is_relative_to(Path(sys.prefix).resolve()))
            self.assertEqual(path.read_bytes()[:4], b'\x7fELF')

    def test_download_info(self):
        value = hf_xet.PyXetDownloadInfo('not-created.bin', '0' * 64, 17)
        self.assertEqual((value.destination_path, value.hash, value.file_size), ('not-created.bin', '0' * 64, 17))
        value.destination_path = 'also-not-created.bin'
        self.assertEqual(value.destination_path, 'also-not-created.bin')

    def test_upload_info(self):
        value = hf_xet.PyXetUploadInfo('1' * 64, 19)
        self.assertEqual((value.hash, value.file_size, value.filesize), ('1' * 64, 19, 19))
        with self.assertRaises(AttributeError):
            value.hash = '2' * 64

    def test_pointer_compatibility(self):
        value = hf_xet.PyPointerFile('not-created.bin', '3' * 64, 23)
        self.assertIsInstance(value, hf_xet.PyXetDownloadInfo)
        self.assertEqual((value.path, value.filesize), ('not-created.bin', 23))
        value.path = 'changed.bin'
        self.assertEqual(value.destination_path, 'changed.bin')

    def test_unsigned_size_validation(self):
        with self.assertRaises(OverflowError):
            hf_xet.PyXetUploadInfo('0' * 64, -1)
        with self.assertRaises(OverflowError):
            hf_xet.PyXetDownloadInfo('unused.bin', '0' * 64, 1 << 64)

    def test_transfer_api_presence(self):
        for name in ('upload_files', 'upload_bytes', 'download_files'):
            self.assertTrue(callable(getattr(hf_xet, name)))
        # Deliberately do not invoke remote transfer or signal-shutdown APIs.


class LocalHashChecks(unittest.TestCase):
    def test_empty_file_list(self):
        self.assertEqual(hf_xet.hash_files([]), [])

    def test_local_hashing(self):
        with tempfile.TemporaryDirectory() as temp:
            paths = [Path(temp) / str(n) for n in range(3)]
            contents = [b'hf-xet offline wheel check\n', b'hf-xet offline wheel check\n', b'different local content\n']
            for path, data in zip(paths, contents):
                path.write_bytes(data)
            result = hf_xet.hash_files([str(p) for p in paths])
            self.assertEqual(len(result), 3)
            self.assertEqual([r.file_size for r in result], [len(data) for data in contents])
            self.assertEqual(result[0].hash, result[1].hash)
            self.assertNotEqual(result[0].hash, result[2].hash)
            self.assertTrue(all(len(r.hash) == 64 for r in result))
            self.assertEqual([p.read_bytes() for p in paths], contents)


suite = unittest.defaultTestLoader.loadTestsFromModule(sys.modules[__name__])
result = unittest.TextTestRunner(verbosity=2).run(suite)
expected = 9
passed = result.wasSuccessful() and result.testsRun == expected and not result.skipped
OUTPUT.parent.mkdir(parents=True, exist_ok=True)
OUTPUT.write_text(json.dumps({'passed': passed, 'version': VERSION, 'python': sys.version,
    'executable': sys.executable, 'venv': sys.prefix, 'module_origin': hf_xet.__file__,
    'tests': result.testsRun, 'failures': len(result.failures), 'errors': len(result.errors),
    'skips': len(result.skipped), 'helper_sha256': hashlib.sha256(Path(__file__).read_bytes()).hexdigest(),
    'scope': 'Supplemental installed-wheel smoke checks: native import, metadata, object behavior and local hashing. Not upstream tests or remote Hub/CAS transfer acceptance; workspace tests have separate evidence.'}, indent=2) + '\n')
raise SystemExit(0 if passed else 1)
