#!/usr/bin/env python3
"""Build-only embedding adjustment; restore pristine upstream files for tests."""
from pathlib import Path
import hashlib
import json
import subprocess
import sys
import sysconfig

COMMIT = "e31bbb5ddb67e898ce74359b9335c15825f240b7"
mode, version, output = sys.argv[1], sys.argv[2], Path(sys.argv[3]).resolve()
assert version == "1.3.2", version
assert subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip() == COMMIT
manifest = Path("hf_xet/Cargo.toml")
output.mkdir(parents=True, exist_ok=True)


def save(name, data):
    (output / name).write_text(json.dumps(data, indent=2) + "\n")


def locks():
    return {str(p): hashlib.sha256(p.read_bytes()).hexdigest()
            for p in (Path("Cargo.lock"), Path("hf_xet/Cargo.lock"))}


if mode == "build":
    subprocess.run(["git", "diff", "--exit-code", "HEAD"], check=True)
    original = manifest.read_text()
    assert original.count('    "auto-initialize",\n') == 1
    (output / "Cargo.toml.upstream").write_bytes(manifest.read_bytes())
    manifest.write_text(original.replace('    "auto-initialize",\n', ""))
    save("source.json", {
        "version": version, "commit": COMMIT, "lock_sha256": locks()["hf_xet/Cargo.lock"],
        "locks": locks(),
        "scope": "Remove embedding auto-initialize only for the extension wheel build; no Rust source or test changes.",
    })
    (output / "build-source.patch").write_bytes(
        subprocess.check_output(["git", "diff", "HEAD", "--", "hf_xet"]))
elif mode == "native":
    assert sysconfig.get_config_var("Py_ENABLE_SHARED"), "Native tests require shared-library Python"
    (output / "Cargo.toml.before-native").write_bytes(manifest.read_bytes())
    upstream = subprocess.check_output(["git", "show", "HEAD:hf_xet/Cargo.toml"])
    assert upstream == (output / "Cargo.toml.upstream").read_bytes()
    manifest.write_bytes(upstream)
    subprocess.run(["git", "diff", "--exit-code", "HEAD"], check=True)
    save("native-environment.json", {
        "version": version, "python": sys.version, "executable": sys.executable,
        "shared_python": sysconfig.get_config_var("Py_ENABLE_SHARED"),
        "scope": "Unmodified upstream Linux CI workspace and separate hf_xet crate tests; shared Python is for Rust embedding, not the installed-wheel interpreter matrix.",
    })
    (output / "native-source.patch").write_bytes(
        subprocess.check_output(["git", "diff", "HEAD"]))
elif mode == "restore":
    # Check before restoration so no test-time tracked source changes are hidden.
    subprocess.run(["git", "diff", "--exit-code", "HEAD"], check=True)
    assert locks() == json.loads((output / "source.json").read_text())["locks"]
    manifest.write_bytes((output / "Cargo.toml.before-native").read_bytes())
else:
    raise ValueError(mode)
