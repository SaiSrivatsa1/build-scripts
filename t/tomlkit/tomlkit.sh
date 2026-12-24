#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tomlkit
# Version       : 0.13.2
# Source repo   : https://github.com/sdispater/tomlkit
# Tested on     : UBI:9.6
# Language      : Python
# Ci-Check      : True
# Script License: Apache License, Version 2 or later
# Maintainer    : Build Scripts Team <build-scripts@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - tomlkit is a pure Python library (PyPI: tomlkit) that provides
#     style-preserving TOML parsing and serialization for Python projects.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Test deps: pytest, pytest-cov, PyYAML.
#   - Upstream git tags have no 'v' prefix (e.g., 0.13.2).
#   - Tests: pytest tests/ → 859 passed on Python 3.11 and 3.12.
#   - Tracking issue: LOZPY-408
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="tomlkit"
PACKAGE_URL="https://github.com/sdispater/tomlkit"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 0.13.2)
PACKAGE_VERSION="${1:-0.13.2}"
# Strip leading 'v' if caller passes v0.13.2 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs test dependencies then runs the upstream pytest suite.
# Tests live under tests/test_*.py.
# Expected: 859 passed on Python 3.11 and 3.12.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install pytest-cov PyYAML
    log_info "Running tomlkit test suite..."
    pytest tests/ -v
    log_info "tomlkit test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
