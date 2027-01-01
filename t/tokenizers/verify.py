from pathlib import Path
import importlib.machinery
import json
import shutil
import subprocess
import sys

out = Path(sys.argv[1]).resolve() / "native-tests"
out.mkdir(exist_ok=True, parents=True)
receipt = dict(package="tokenizers", passed=False, commands=[])
receipt['source_commit'] = subprocess.check_output(['git','rev-parse','HEAD'], text=True).strip()
def run(command, log, cwd=None):
    with (out/log).open("w") as stream:
        proc = subprocess.run(command, cwd=cwd, stdout=stream, stderr=subprocess.STDOUT)
    receipt["commands"].append(dict(command=command, exit_code=proc.returncode, log=log))
    print((out/log).read_text(errors='replace'), flush=True)
    proc.check_returncode()
try:
    # Preserve upstream fixture downloads, test selection, and Cargo test features.
    original_lock = Path(__file__).with_name("core-test.Cargo.lock")
    shutil.copy2(original_lock, "tokenizers/Cargo.lock")
    failures = []
    for component in ("tokenizers", "bindings/python"):
        if component == "bindings/python":
            run([sys.executable, "-m", "pip", "install", "datasets==4.8.4", "pyarrow==23.0.1"], "python-test-dependencies.log")
        command = ["make", "test"]
        logfile = "rust-tests.log" if component == "tokenizers" else "python-tests.log"
        with (out/logfile).open("w") as stream:
            proc = subprocess.run(command, cwd=component, stdout=stream, stderr=subprocess.STDOUT)
        receipt["commands"].append(dict(command=command, cwd=component, log=logfile, exit_code=proc.returncode))
        if proc.returncode:
            failures.append(component)
    assert Path("tokenizers/Cargo.lock").read_bytes() == original_lock.read_bytes(), "Core test lock changed"
    assert not failures, "Upstream make test failed in " + ", ".join(failures)
    receipt["passed"] = True
finally:
    (out / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
