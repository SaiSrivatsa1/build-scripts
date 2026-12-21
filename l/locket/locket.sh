#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : locket
# Version       : 1.0.0
# Source repo   : https://github.com/mwilliamson/locket.py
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
#   - locket is a pure Python library (PyPI: locket) that implements
#     file-based locks for Python on Linux and Windows.
#   - Pure Python wheel (py2.py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags have no 'v' prefix (e.g., 1.0.0).
#   - Test deps: pytest, spur.local (spur)
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="locket"
PACKAGE_URL="https://github.com/mwilliamson/locket.py"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 1.0.0)
PACKAGE_VERSION="${1:-1.0.0}"
# Strip leading 'v' if caller passes v1.0.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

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
    pip install pytest "spur.local>=0.3.7,<0.4"
    log_info "Running locket test suite..."
    pytest tests/
    log_info "locket test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
