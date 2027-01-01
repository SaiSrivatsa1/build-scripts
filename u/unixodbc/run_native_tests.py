from pathlib import Path
import json
import subprocess
import sys

directory = Path(__file__).resolve().parent
profile = json.loads((directory / "native-profile.json").read_text())
output = Path(sys.argv[1]) / "native-tests"
source = (output / "source-sha256").read_text().strip()
assert source == profile["archive_sha256"]
receipt = dict(package=profile["package"], source_sha256=source, scope=profile["scope"], passed=False, commands=[])
def run(command, log):
    with (output / log).open("w") as stream:
        result = subprocess.run(command, stdout=stream, stderr=subprocess.STDOUT)
    receipt["commands"].append(dict(command=command, exit_code=result.returncode, log=log))
    print((output / log).read_text(errors="replace"), flush=True)
    result.check_returncode()

try:
    run(["make", "check"], "make-check.log")
    prefix = Path.cwd() / "native-install"
    exe = output / "odbc-smoke"
    run(["gcc", str(directory / "odbc_smoke.c"), "-I"+str(prefix/"include"), "-L"+str(prefix/"lib"), "-Wl,-rpath,"+str(prefix/"lib"), "-lodbc", "-o", str(exe)], "smoke-compile.log")
    run([str(exe)], "native-api-smoke.log")
    receipt["passed"] = True
finally:
    (output / "receipt.json").write_text(json.dumps(receipt, indent=2) + "\n")
