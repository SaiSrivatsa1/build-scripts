"""Run upstream tests outside the checkout and retain installed-origin/JUnit proof."""
from pathlib import Path
import importlib
import importlib.metadata
import json
import os
import shutil
import subprocess
import sys
import sysconfig
import tempfile
import xml.etree.ElementTree as ET

package, version, source_arg, output_arg = sys.argv[1:]
source, output = Path(source_arg).resolve(), Path(output_arg).resolve()
output = output / 'installed-tests'
output.mkdir(parents=True, exist_ok=True)
module = importlib.import_module(package)
origin = Path(module.__file__).resolve()
assert sys.prefix != sys.base_prefix
assert any(origin.is_relative_to(Path(sysconfig.get_path(kind)).resolve())
           for kind in ('purelib', 'platlib')), origin
assert importlib.metadata.version(package) == version
if package == 'ijson':
    native = importlib.import_module('ijson.backends._yajl2')
    assert Path(native.__file__).read_bytes().startswith(b'\x7fELF')
if package == 'jenkspy':
    assert module.jenks_breaks([1, 2, 3, 10, 11, 12], 2) == [1, 3, 12]
receipt = {'package': package, 'version': version, 'origin': str(origin), 'python': sys.version,
           'source_commit': subprocess.check_output(['git', '-C', str(source), 'rev-parse', 'HEAD'], text=True).strip(),
           'passed': False, 'commands': []}
try:
    with tempfile.TemporaryDirectory(prefix=package + '-installed-tests-') as work:
        tests = 'test' if package == 'ijson' else 'tests'
        shutil.copytree(source / tests, Path(work) / tests)
        commands = []
        if package == 'ijson':
            commands.extend([[sys.executable, '-I', '-m', 'unittest', 'discover', '-s', tests, '-t', '.'],
                             [sys.executable, '-I', '-m', 'doctest', str(Path(module.__file__).parent / 'common.py')]])
        commands.append([sys.executable, '-I', '-m', 'pytest', '--import-mode=' + ('importlib' if package == 'jenkspy' else 'prepend'),
                         '-o', 'addopts=', '--junitxml=' + str(output / 'upstream.xml'), tests])
        for index, command in enumerate(commands):
            result = subprocess.run(command, cwd=work, env={k: v for k, v in os.environ.items() if k not in ('PYTHONPATH', 'PYTHONHOME')},
                                    stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            (output / ('command-' + str(index) + '.log')).write_text(result.stdout)
            print(result.stdout, flush=True)
            receipt['commands'].append({'argv': command, 'exit_code': result.returncode})
            assert result.returncode == 0, command
        xml = ET.parse(output / 'upstream.xml').getroot()
        cases = list(xml.iter('testcase'))
        assert cases and not list(xml.iter('failure')) and not list(xml.iter('error'))
        receipt.update(passed=True, tests=len(cases), skipped=len(list(xml.iter('skipped'))))
finally:
    (output / 'receipt.json').write_text(json.dumps(receipt, indent=2) + '\n')
