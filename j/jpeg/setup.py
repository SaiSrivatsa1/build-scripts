"""Build, stage and verify a native payload wheel; none of this ships in the wheel."""
import argparse
from email.parser import BytesParser
import hashlib
import importlib
import importlib.metadata
import json
import os
from pathlib import Path
import platform
import re
import shutil
import sys
import zipfile


def require(condition, message, error=RuntimeError):
    if not condition:
        raise error(message)


def normalize_version(value):
    from packaging.version import Version
    value = re.sub(r"-(?:stable|RELEASE)$", "", re.sub(r"^release-", "", value))
    match = re.fullmatch(r"(\d+)([a-z])", value)  # IJG jpeg: 9e -> 9.post5.
    if match:
        value = f"{match[1]}.post{ord(match[2]) - ord('a') + 1}"
    return str(Version(value))


def stage(args):
    artifact, project = args.artifact.resolve(), args.project.resolve()
    require(args.module.isidentifier(), "Invalid Python module name", ValueError)
    require(not project.exists(), "Staging directory must be new", ValueError)
    require(artifact.is_dir(), str(artifact), FileNotFoundError)
    require(not project.is_relative_to(artifact), "Staging must be outside the artifact", ValueError)
    project.mkdir(parents=True)
    for name in ("setup.py", "pyproject.toml"):
        shutil.copy2(args.package_dir / name, project / name)
    payload = project / args.module
    # Dereference SONAME symlinks; omit original-prefix metadata and libtool files.
    shutil.copytree(artifact, payload, symlinks=False,
                    ignore=shutil.ignore_patterns("env.sh", "manifest.json", "*.la", "__pycache__"))
    shutil.copy2(args.package_dir / "__init__.py", payload / "__init__.py")
    require(any(p.is_file() and (".so" in p.name or p.suffix == ".a")
                for d in ("lib", "lib64") for p in (payload / d).rglob("*")), "no native libraries")
    require(any(p.is_file() for p in (payload / "include").rglob("*")), "No native headers")
    licenses = {p.name: p for root in (artifact, args.source) for p in root.iterdir()
                if p.is_file() and p.name.lower().startswith(("license", "copying", "copyright", "notice"))}
    for relative in args.license_file:
        path = Path(relative)
        require(not path.is_absolute() and ".." not in path.parts, "Invalid license path", ValueError)
        licenses["LICENSE." + relative.replace("/", ".")] = args.source / path
    require(licenses, "No upstream license found")
    for name, path in licenses.items():
        shutil.copy2(path, project / name)


def verify(args):
    evidence = dict(distribution=args.distribution, version=args.version, wheel=args.wheel.name, verified=False,
                    python=platform.python_version(), executable=sys.executable,
                    scope="installed payload integrity; native API tests run separately",
                    portability="platform-specific; system dependencies are not bundled")
    try:
        module = importlib.import_module(args.module)
        origin = Path(module.__file__).resolve()
        require("site-packages" in origin.parts and origin.is_relative_to(Path(sys.prefix).resolve()),
                f"Not importing from the test venv: {origin}")
        version = importlib.metadata.version(re.sub(r"[-_.]+", "-", args.distribution))
        require(version == args.version == module.__version__, "Installed wheel version mismatch")
        with zipfile.ZipFile(args.wheel) as archive:
            require(archive.testzip() is None, "Wheel ZIP CRC failure")
            metadata = [n for n in archive.namelist() if n.endswith(".dist-info/WHEEL")]
            require(len(metadata) == 1, "Expected one WHEEL metadata file")
            headers = BytesParser().parsebytes(archive.read(metadata[0]))
            tags = headers.get_all("Tag", [])
            require(headers.get("Root-Is-Purelib") == "false" and tags == ["py3-none-linux_" + platform.machine()],
                    f"Incorrect native wheel classification: {tags}")
            payload, checked, libraries = args.project / args.module, [], []
            for path in sorted(p for p in payload.rglob("*") if p.is_file()):
                relative, expected = path.relative_to(payload), path.read_bytes()
                member = args.module + "/" + relative.as_posix()
                require(archive.read(member) == expected == (origin.parent / relative).read_bytes(),
                        "Native payload content mismatch: " + member)
                checked.append(member)
                if relative.parts[0] in ("lib", "lib64") and ".so" in relative.name:
                    require(expected.startswith(b"\x7fELF"), "Non-ELF shared library: " + member)
                    libraries.append(member)
            require(libraries, "No shared libraries verified")
            evidence.update(verified=True, module_origin=str(origin), tags=tags, checked_files=checked,
                            shared_libraries=libraries, wheel_sha256=hashlib.sha256(args.wheel.read_bytes()).hexdigest())
    except Exception as exc:
        evidence.update(error=str(exc), error_type=type(exc).__name__)
        raise
    finally:
        args.receipt.parent.mkdir(parents=True, exist_ok=True)
        args.receipt.write_text(json.dumps(evidence, indent=2) + "\n")


def build():
    from setuptools import Distribution, setup
    from wheel.bdist_wheel import bdist_wheel

    class NativeDistribution(Distribution):
        def has_ext_modules(self):
            return True  # Install into platlib; Root-Is-Purelib is false.

    class NativeWheel(bdist_wheel):
        def get_tag(self):
            return "py3", "none", super().get_tag()[2]  # No CPython ABI dependency.

    module = os.environ["NATIVE_WHEEL_MODULE"]
    payload = Path(module)
    require(payload.is_dir(), "Stage the native installation before building")
    setup(version=os.environ["NATIVE_WHEEL_VERSION"], packages=[module],
          package_data={module: [p.relative_to(payload).as_posix() for p in sorted(payload.rglob("*")) if p.is_file()]},
          include_package_data=False, zip_safe=False, distclass=NativeDistribution,
          license_files=["LICENSE*", "COPYING*", "COPYRIGHT*", "NOTICE*", "License*", "Copyright*"],
          cmdclass={"bdist_wheel": NativeWheel})


def main():
    if len(sys.argv) < 2 or sys.argv[1] not in ("version", "stage", "verify"):
        return build()  # Standard setuptools / PEP 517 commands.
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("version").add_argument("value")
    for command, paths, strings in (
        ("stage", ("artifact", "source", "package-dir", "project"), ("module",)),
        ("verify", ("wheel", "project", "receipt"), ("module", "distribution", "version")),
    ):
        sub = commands.add_parser(command)
        for name in paths + strings:
            sub.add_argument("--" + name, type=Path if name in paths else str, required=True)
        if command == "stage":
            sub.add_argument("--license-file", action="append", default=[])
    args = parser.parse_args()
    if args.command == "version":
        print(normalize_version(args.value))
    else:
        {"stage": stage, "verify": verify}[args.command](args)


if __name__ == "__main__":
    main()
