#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : asttokens
# Version       : v3.0.0
# Source repo   : https://github.com/gristlabs/asttokens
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
#   - asttokens annotates Python abstract syntax trees (ASTs) with the
#     positions of tokens and text in the source code.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags use a 'v' prefix (e.g., v3.0.0).
#   - Test dependencies: pytest, astroid.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="asttokens"
PACKAGE_URL="https://github.com/gristlabs/asttokens"
NOARCH="true"

# Upstream git tags are prefixed with 'v' (e.g., v3.0.0)
PACKAGE_VERSION="${1:-v3.0.0}"
pre_clone(){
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
# Installs test dependencies and runs the upstream pytest test suite.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install "astroid>=2,<4" pytest

    log_info "Running asttokens test suite..."
    pytest tests/ -v
    log_info "asttokens test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
