#!/usr/bin/env python3
"""Regression tests for 20 version-only native payload wheel projects.

Run with: python -m unittest discover -s l/libiconv -p test_wheel_packaging.py -v
Requires setuptools>=68,<81, wheel>=0.41,<0.46, build, packaging and tomli on Python<3.11.
Tests use synthetic ELF bytes, not real native libraries: they test packaging,
installation integrity and failure handling, not ABI compatibility or C APIs.
"""
import argparse
import ast
import importlib.util
import json
import os
from pathlib import Path
import platform
import shutil
import subprocess
import sys
import tempfile
import unittest
import zipfile

try:
    import tomllib
except ImportError:
    import tomli as tomllib

ROOT = Path(__file__).resolve().parents[2]
PACKAGES = {
    "jansson": "2.14", "jpeg": "9e", "lame": "3.100", "lcms2": "2.12",
    "libarchive": "3.7.7", "libcurl": "8.12.1", "libev": "4.33",
    "libevent": "release-2.1.12-stable", "libiconv": "1.16", "libpq": "17.4",
    "libsodium": "1.0.18-RELEASE", "libsolv": "0.7.24", "libunistring": "0.9.10",
    "libuuid": "2.32.1", "libvpx-1.13.1": "1.0.0", "libwebp": "1.3.2",
}
spec = importlib.util.spec_from_file_location("native_wheel", ROOT / "l/libiconv/setup.py")
helper = importlib.util.module_from_spec(spec)
spec.loader.exec_module(helper)


def run(*args, **kwargs):
    result = subprocess.run(args, text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, **kwargs)
    if result.returncode:
        raise AssertionError(f"Command failed: {args}\n{result.stdout}")
    return result


def fixture(root):
    artifact, source = root / "artifact", root / "source"
    (artifact / "lib").mkdir(parents=True)
    (artifact / "include").mkdir()
    source.mkdir()
    (artifact / "lib/libfixture.so.1").write_bytes(b"\x7fELF" + b"synthetic packaging test payload")
    (artifact / "lib/libfixture.so").symlink_to("libfixture.so.1")
    (artifact / "include/fixture.h").write_text("int fixture(void);\n")
    (artifact / "env.sh").write_text('export OLD_PREFIX="/not/portable"\n')
    (artifact / "manifest.json").write_text('{}\n')
    (source / "COPYING").write_text("Synthetic fixture license\n")
    return artifact, source


class NativeWheelTests(unittest.TestCase):
    def test_all_native_modules_are_version_only(self):
        for name in list(PACKAGES) + ["fmt", "fontconfig", "icu", "jxrlib"]:
            with self.subTest(package=name):
                path = ROOT / name[0] / name / "__init__.py"
                tree = ast.parse(path.read_text())
                self.assertEqual([type(node) for node in tree.body],
                                 [ast.ImportFrom, ast.Assign, ast.Delete])
                self.assertEqual(tree.body[1].targets[0].id, "__version__")
                self.assertEqual(tree.body[2].targets[0].id, "_version")

    def test_existing_native_projects_version_only(self):
        projects = {"fmt": ("9.1.0", "WRAPPER_PACKAGE_VERSION"),
                    "jxrlib": ("1.1", "WRAPPER_PACKAGE_VERSION"),
                    "fontconfig": ("2.16.2", "FONTCONFIG_PYTHON_VERSION"),
                    "icu": ("73.1", "ICU_PYTHON_PACKAGE_VERSION")}
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            run(sys.executable, "-m", "venv", str(root / "venv"))
            python = str(root / "venv/bin/python")
            site = run(python, "-c", "import sysconfig; print(sysconfig.get_path('platlib'))").stdout.strip()
            platform_tag = "linux_" + platform.machine()
            for name, (version, version_var) in projects.items():
                with self.subTest(package=name):
                    package = ROOT / name[0] / name
                    project = root / name
                    project.mkdir()
                    payload = project / "python_package" / name if name in ("fontconfig", "icu") else project / name
                    (payload / "lib").mkdir(parents=True)
                    (payload / "include").mkdir()
                    (payload / "lib/libfixture.so").write_bytes(b"\x7fELF synthetic fixture")
                    (payload / "include/fixture.h").write_text("int fixture(void);\n")
                    (project / "LICENSE").write_text("Synthetic fixture license\n")
                    shutil.copy2(package / "__init__.py", payload / "__init__.py")
                    for filename in ("setup.py", "setup.cfg", "pyproject.toml", "MANIFEST.in"):
                        if (package / filename).exists():
                            shutil.copy2(package / filename, project / filename)
                    env = dict(os.environ, **{version_var: version})
                    run(sys.executable, "setup.py", "bdist_wheel", "--plat-name=" + platform_tag,
                        cwd=project, env=env)
                    wheels = list((project / "dist").glob("*.whl"))
                    self.assertEqual(len(wheels), 1)
                    with zipfile.ZipFile(wheels[0]) as archive:
                        self.assertEqual([n for n in archive.namelist() if n.endswith(".py")],
                                         [name + "/__init__.py"])
                        self.assertFalse(any("_fontconfig" in n or "icu_wrapper" in n for n in archive.namelist()))
                    run(python, "-m", "pip", "install", "--no-index", "--no-deps", "--ignore-requires-python",
                        "--platform", platform_tag, "--target", site, str(wheels[0]), cwd=root)
                    run(python, "-I", "-c",
                        "import importlib, sys; m = importlib.import_module(sys.argv[1]); "
                        "assert m.__version__ == sys.argv[2]; "
                        "assert not [n for n in vars(m) if not n.startswith('__')]",
                        name, version, cwd=root)

    def test_version_mapping(self):
        for old, expected in [("9e", "9.post5"), ("release-2.1.12-stable", "2.1.12"),
                              ("1.0.18-RELEASE", "1.0.18"), ("v2.14", "2.14"),
                              ("3.100", "3.100"), ("1.0.0", "1.0.0")]:
            self.assertEqual(helper.normalize_version(old), expected)
        with self.assertRaises(ValueError):
            helper.normalize_version("not-a-release")

    def test_staging_rejects_empty_artifact(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            artifact, source = fixture(root)
            shutil.rmtree(artifact / "lib")
            args = argparse.Namespace(artifact=artifact, source=source, project=root / "project",
                                      package_dir=ROOT / "l/libiconv", module="libiconv", license_file=[])
            with self.assertRaisesRegex(RuntimeError, "no native libraries"):
                helper.stage(args)

    def test_all_package_projects_build_and_install(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            run(sys.executable, "-m", "venv", str(root / "venv"))
            python = str(root / "venv/bin/python")
            site = run(python, "-c", "import sysconfig; print(sysconfig.get_path('platlib'))").stdout.strip()
            platform_tag = "linux_" + platform.machine()
            for name, upstream in PACKAGES.items():
                with self.subTest(package=name):
                    package = ROOT / name[0] / name
                    metadata = tomllib.loads((package / "pyproject.toml").read_text())
                    self.assertEqual(metadata["project"]["name"], name)
                    self.assertTrue(json.loads((package / "build_info.json").read_text())["wheel_build"])
                    script = (package / (name + ".sh")).read_text()
                    self.assertIn('_build_native_payload_wheel || report_wheel_fail', script)
                    for filename in ("setup.py", "__init__.py", "build_native_wheel.sh"):
                        self.assertEqual((package / filename).read_bytes(), (ROOT / "l/libiconv" / filename).read_bytes())
                    run("bash", "-n", str(package / (name + ".sh")))
                    run("bash", "-n", str(package / "build_native_wheel.sh"))
                    work = root / name
                    work.mkdir()
                    artifact, source = fixture(work)
                    module = name.replace("-", "_").replace(".", "_")
                    project = work / "project"
                    args = argparse.Namespace(artifact=artifact, source=source, project=project,
                                              package_dir=package, module=module, license_file=[])
                    helper.stage(args)
                    self.assertFalse((project / module / "env.sh").exists())
                    self.assertFalse((project / module / "manifest.json").exists())
                    self.assertFalse((project / module / "lib/libfixture.so").is_symlink())
                    version = helper.normalize_version(upstream)
                    # Exercise the real PEP 517 build path, with synthetic Linux payloads even on macOS.
                    env = dict(os.environ, NATIVE_WHEEL_MODULE=module, NATIVE_WHEEL_VERSION=version,
                               _PYTHON_HOST_PLATFORM="linux-" + platform.machine())
                    run(sys.executable, "-m", "build", "--wheel", "--no-isolation", cwd=project, env=env)
                    wheels = list((project / "dist").glob("*.whl"))
                    self.assertEqual(len(wheels), 1)
                    wheel = wheels[0]
                    with zipfile.ZipFile(wheel) as archive:
                        self.assertTrue(any(n.endswith("/COPYING") and ".dist-info/" in n for n in archive.namelist()))
                    # Synthetic platform override only in this test; production uses a native Linux venv.
                    run(python, "-m", "pip", "install", "--no-index", "--no-deps", "--ignore-requires-python",
                        "--platform", platform_tag, "--target", site, str(wheel), cwd=root)
                    command = [python, "-I", str(package / "setup.py"), "verify", "--wheel", str(wheel),
                               "--project", str(project), "--module", module, "--distribution", name,
                               "--version", version, "--receipt", str(work / "evidence.json")]
                    run(*command, cwd=root)
                    self.assertTrue(json.loads((work / "evidence.json").read_text())["verified"])
                    run(python, "-I", "-c",
                        "import importlib, sys; m = importlib.import_module(sys.argv[1]); "
                        "assert not [n for n in vars(m) if not n.startswith('__')]",
                        module, cwd=root)
                    # Tampered installed payload must fail, not merely import successfully.
                    (Path(site) / module / "lib/libfixture.so").write_bytes(b"corrupt")
                    result = subprocess.run(command, cwd=root, text=True, capture_output=True)
                    self.assertNotEqual(result.returncode, 0)
                    self.assertFalse(json.loads((work / "evidence.json").read_text())["verified"])


if __name__ == "__main__":
    unittest.main()
