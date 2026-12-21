#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : argon2-cffi
# Version       : 23.1.0
# Source repo   : https://github.com/hynek/argon2-cffi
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
#   - argon2-cffi is a high-level Python wrapper for Argon2, a secure password
#     hashing algorithm.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime dependency: argon2-cffi-bindings.
#   - Upstream git tags have no 'v' prefix (e.g., 23.1.0).
#   - Test dependencies: hypothesis, pytest.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="argon2-cffi"
PACKAGE_URL="https://github.com/hynek/argon2-cffi"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 23.1.0)
PACKAGE_VERSION="${1:-23.1.0}"
# Strip leading 'v' if caller passes v23.1.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip gcc"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv gcc"
SLES_DEP_PKGS="git python3 python3-devel python3-pip gcc"

# =============================================================================
# CALLBACK: custom_test_command
# Installs test dependencies and runs the upstream pytest test suite.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install hypothesis pytest

    log_info "Running argon2-cffi test suite..."
    pytest tests/ -v
    log_info "argon2-cffi test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
