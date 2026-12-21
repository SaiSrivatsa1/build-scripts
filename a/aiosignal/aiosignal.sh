#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aiosignal
# Version       : 1.4.0
# Source repo   : https://github.com/aio-libs/aiosignal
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
#   - aiosignal is a pure Python library (PyPI: aiosignal) for managing
#     callbacks in asyncio applications.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags use a 'v' prefix (e.g., v1.4.0).
#   - Test deps: pytest, pytest-asyncio.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="aiosignal"
PACKAGE_URL="https://github.com/aio-libs/aiosignal"
NOARCH="true"

# Upstream git tags use a 'v' prefix (e.g., v1.4.0)
PACKAGE_VERSION="${1:-1.4.0}"
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# CALLBACK: pre_clone
# Ensure PACKAGE_VERSION carries the 'v' prefix for git checkout
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" != v* ]]; then
        PACKAGE_VERSION="v${PACKAGE_VERSION}"
    fi
}

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs test dependencies and runs the upstream pytest suite.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install pytest pytest-asyncio
    log_info "Running aiosignal test suite..."
    pytest tests/ -v
    log_info "aiosignal test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
