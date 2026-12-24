#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : blinker
# Version       : 1.6.2
# Source repo   : https://github.com/pallets-eco/blinker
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
#   - blinker is a pure Python library providing fast, simple object-to-object
#     and broadcast signaling for Python applications.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - No runtime dependencies.
#   - Upstream git tags have no 'v' prefix (e.g., 1.6.2).
#   - Tests: pytest → 31 passed on Python 3.11 and 3.12.
#     pyproject.toml sets asyncio_mode = "auto", so pytest-asyncio is required.
#   - Tracking issue: LOZPY-385
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="blinker"
PACKAGE_URL="https://github.com/pallets-eco/blinker"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 1.6.2)
PACKAGE_VERSION="${1:-1.6.2}"
# Strip leading 'v' if caller passes v1.6.2 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Runs the upstream pytest suite.
# Expected: 31 passed on Python 3.11 and 3.12.
# pytest-asyncio is required: pyproject.toml sets asyncio_mode = "auto" which
# causes pytest to error if the plugin is not installed.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install pytest-asyncio

    log_info "Running blinker test suite..."
    pytest tests/ -v
    log_info "blinker test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
