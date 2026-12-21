#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : exceptiongroup
# Version       : 1.2.2
# Source repo   : https://github.com/agronholm/exceptiongroup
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
#   - exceptiongroup is a pure Python library backporting PEP 654 (PyPI: exceptiongroup).
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags have no 'v' prefix (e.g., 1.2.2).
#   - Test deps: pytest.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="exceptiongroup"
PACKAGE_URL="https://github.com/agronholm/exceptiongroup"
NOARCH="true"

PACKAGE_VERSION="${1:-1.2.2}"
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs pytest and runs the upstream test suite.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install pytest
    log_info "Running exceptiongroup test suite..."
    pytest tests/ -v
    log_info "exceptiongroup test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
