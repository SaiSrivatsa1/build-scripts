from pathlib import Path
import importlib.machinery
import json
import shutil
import subprocess
import sys

out = Path(sys.argv[1]).resolve() / "native-tests"
out.mkdir(exist_ok=True, parents=True)
receipt = dict(package="ruamel.yaml.clib", passed=False, commands=[])
receipt['source_sha256'] = (out/'source-sha256').read_text().strip()
def run(command, log, cwd=None):
    with (out/log).open("w") as stream:
        proc = subprocess.run(command, cwd=cwd, stdout=stream, stderr=subprocess.STDOUT)
    receipt["commands"].append(dict(command=command, exit_code=proc.returncode, log=log))
    print((out/log).read_text(errors='replace'), flush=True)
    proc.check_returncode()
try:
    receipt["scope"] = "Package-local installed native reader, emitter, invalid input tests; sdist ships no upstream tests."
    import _ruamel_yaml as native
    from io import StringIO
    from importlib.metadata import version
    from ruamel.yaml import YAML
    from ruamel.yaml.error import YAMLError
    assert version("ruamel.yaml.clib") == "0.2.12"
    assert any(str(native.__file__).endswith(s) for s in importlib.machinery.EXTENSION_SUFFIXES)
    yaml = YAML(typ="safe", pure=False)
    assert yaml.Parser is native.CParser and yaml.Emitter is native.CEmitter
    value = yaml.load("greeting: héllo\nitems: [1, 2, 3]\n")
    assert value == {"greeting": "héllo", "items": [1, 2, 3]}
    stream = StringIO()
    yaml.dump(value, stream)
    assert yaml.load(stream.getvalue()) == value
    try:
        yaml.load("items: [1, 2")
    except YAMLError:
        pass
    else:
        raise AssertionError("Invalid document accepted")
    receipt["commands"].append(dict(command=[sys.executable, "-I", __file__], exit_code=0, native_module=native.__file__))
    receipt["passed"] = True
finally:
    (out / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
