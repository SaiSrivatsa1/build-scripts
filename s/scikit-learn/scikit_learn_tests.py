"""Selected upstream installed-wheel tests, with exact origin and raw receipts.

Network datasets and optional dataframe/plotting integrations are not required;
upstream importorskip/fixture policies apply. Any collected failure is fatal.
"""
from pathlib import Path
import importlib.metadata
import json
import os
import subprocess
import sys
import tempfile
import xml.etree.ElementTree as ET
import sklearn
import sklearn.__check_build._check_build as native

source, output, version = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve() / 'installed-tests', sys.argv[3]
output.mkdir(parents=True, exist_ok=True)
origin = Path(native.__file__).resolve()
assert sys.prefix != sys.base_prefix and origin.is_relative_to(Path(sys.prefix).resolve())
assert 'site-packages' in origin.parts and origin.read_bytes().startswith(b'\x7fELF')
assert importlib.metadata.version('scikit-learn') == version
root = Path(sklearn.__file__).resolve().parent
receipt = dict(passed=False, package='scikit-learn', version=version, origin=str(origin), python=sys.version,
               source_commit=subprocess.check_output(['git', '-C', str(source), 'rev-parse', 'HEAD'], text=True).strip(),
               scope='Selected linear_model/test_base, cluster/test_k_means and preprocessing/test_data modules; not the full upstream suite.', commands=[])
try:
    with tempfile.TemporaryDirectory(prefix='sklearn-wheel-tests-') as work:
        tests = [root / name for name in ('linear_model/tests/test_base.py', 'cluster/tests/test_k_means.py', 'preprocessing/tests/test_data.py')]
        assert all(test.is_file() for test in tests)
        command = [sys.executable, '-I', '-m', 'pytest', '-q', '--import-mode=importlib', '-o', 'addopts=', '--junitxml=' + str(output/'upstream.xml'), *map(str, tests)]
        env = {k:v for k,v in os.environ.items() if k not in ('PYTHONPATH', 'PYTHONHOME')}
        env.update(SKLEARN_SKIP_NETWORK_TESTS='1', SKLEARN_RUN_FLOAT32_TESTS='1')
        with (output/'command-0.log').open('w') as log:
            result = subprocess.run(command, cwd=work, env=env, stdout=log, stderr=subprocess.STDOUT)
        print((output/'command-0.log').read_text(), flush=True)
        receipt['commands'].append(dict(argv=command, exit_code=result.returncode))
        xml = ET.parse(output/'upstream.xml').getroot()
        receipt.update(tests=len(list(xml.iter('testcase'))), skipped=len(list(xml.iter('skipped'))))
        assert result.returncode == 0 and not list(xml.iter('failure')) and not list(xml.iter('error'))
        assert receipt['tests'] > receipt['skipped']
        receipt['passed'] = True
finally:
    (output/'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
