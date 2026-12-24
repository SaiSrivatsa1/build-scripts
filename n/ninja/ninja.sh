#!/bin/bash -e

# -----------------------------------------------------------------------------
# Package       : ninja
# Version       : v1.10.2
# Source repo   : https://github.com/ninja-build/ninja
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License 2.0
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Notes:
#   - Ninja is a small build system with a focus on speed.
#   - The package is available on PyPI as "ninja".
#   - NOARCH=true is used to install the package from PyPI.
#   - The upstream source-tree pytest tests are not used because the
#     PyPI package is being validated.
#   - A small pytest suite is used to validate the installed PyPI package.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# -----------------------------------------------------------------------------
# Package metadata
# -----------------------------------------------------------------------------

PACKAGE_NAME="ninja"
PACKAGE_VERSION="${1:-v1.10.2}"
PACKAGE_URL="https://github.com/ninja-build/ninja"

NOARCH="true"

# -----------------------------------------------------------------------------
# System dependencies
# -----------------------------------------------------------------------------

RH_DEP_PKGS="git python3-devel python3-pip gcc gcc-c++"

DEB_DEP_PKGS="git python3-dev python3-pip python3-venv build-essential"

SLES_DEP_PKGS="git python3-devel python3-pip gcc gcc-c++"

# -----------------------------------------------------------------------------
# Test installed PyPI package.
# -----------------------------------------------------------------------------

custom_test_command() {

    log_info "Installing test dependencies..."

    pip install --upgrade pytest

    log_info "Creating PyPI package tests..."

    cat > test_ninja.py <<'EOF'
import subprocess
import ninja


def test_ninja_import():
    assert ninja is not None


def test_ninja_version():
    assert ninja.__version__ == "1.10.2"


def test_ninja_executable():
    result = subprocess.run(
        ["ninja", "--version"],
        capture_output=True,
        text=True,
        check=True,
    )

    assert result.returncode == 0
    assert result.stdout.strip()
EOF

    log_info "Running ninja tests..."

    set -o pipefail
    pytest test_ninja.py | tee test_logs.txt
}

# -----------------------------------------------------------------------------
# Source common Python build and test template.
# -----------------------------------------------------------------------------

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
