#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : jupyterlab
# Version       : v4.3.6
# Source repo   : https://github.com/jupyterlab/jupyterlab
# Tested on     : UBI:9.6
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to v4.3.6, overridable as $1
# =============================================================================
PACKAGE_NAME="jupyterlab"
PACKAGE_VERSION="${1:-v4.3.6}"
PACKAGE_URL="https://github.com/jupyterlab/jupyterlab"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building jupyterlab
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PYPI_VERSION="${PACKAGE_VERSION#v}"
# Build from the official sdist, which includes prebuilt frontend assets.
WHEEL_BUILD_OPTS=".release-source"

# =============================================================================
# CALLBACK: pre_wheel
# Runs before the wheel is assembled
# =============================================================================
pre_wheel() {
    python3 - "${PYPI_VERSION}" <<'PY_PREPARE'
"""Prepare the verified official sdist for the template's wheel build."""
import hashlib
import io
import json
from pathlib import Path
import sys
import tarfile
import urllib.request

def main(version):
    destination = Path(".release-source")
    marker = destination / ".prepared-version"
    if destination.exists():
        if marker.is_file() and marker.read_text() == version:
            return
        raise RuntimeError("Use a fresh build directory: .release-source already exists")
    with urllib.request.urlopen(
        f"https://pypi.org/pypi/jupyterlab/{version}/json", timeout=60
    ) as response:
        metadata = json.load(response)
    sdist = next(item for item in metadata["urls"] if item["packagetype"] == "sdist")
    with urllib.request.urlopen(sdist["url"], timeout=120) as response:
        data = response.read()
    if hashlib.sha256(data).hexdigest() != sdist["digests"]["sha256"]:
        raise RuntimeError("JupyterLab source archive checksum mismatch")
    # Copy regular files only; reject links and path traversal on all supported Python versions.
    with tarfile.open(fileobj=io.BytesIO(data), mode="r:gz") as archive:
        members = archive.getmembers()
        roots = {Path(member.name).parts[0] for member in members}
        if len(roots) != 1:
            raise RuntimeError("Expected one archive root")
        for member in members:
            parts = Path(member.name).parts
            if Path(member.name).is_absolute() or ".." in parts:
                raise RuntimeError("Unsafe archive path")
            if not (member.isdir() or member.isfile()):
                raise RuntimeError("Unsupported archive entry")
        destination.mkdir()
        for member in members:
            path = destination.joinpath(*Path(member.name).parts[1:])
            if member.isdir():
                path.mkdir(parents=True, exist_ok=True)
            else:
                path.parent.mkdir(parents=True, exist_ok=True)
                with archive.extractfile(member) as source:
                    path.write_bytes(source.read())
        marker.write_text(version)

if __name__ == "__main__":
    main(sys.argv[1])
PY_PREPARE
}

# =============================================================================
# CALLBACK: custom_test_command
# Replaces the template's default test command
# =============================================================================
custom_test_command() {
    # Exercise the installed CLI and verify bundled frontend assets.
    (cd /tmp && python - <<'PY_SMOKE'
"""Check the installed CLI and release frontend assets."""
from pathlib import Path
from importlib.metadata import version
import subprocess
import sys

import jupyterlab

actual = subprocess.check_output(
    [sys.executable, "-m", "jupyterlab", "--version"], text=True
).strip()
assert actual == version("jupyterlab"), actual
root = Path(jupyterlab.__file__).parent
for asset in (
    "static/package.json",
    "schemas/@jupyterlab/shortcuts-extension/shortcuts.json",
    "themes/@jupyterlab/theme-light-extension/index.css",
):
    assert (root / asset).is_file(), asset
print("JupyterLab CLI and frontend assets passed")
PY_SMOKE
    )
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
