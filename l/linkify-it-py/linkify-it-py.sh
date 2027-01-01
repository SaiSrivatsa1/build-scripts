#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : linkify-it-py
# Version       : v2.0.0
# Source repo   : https://github.com/tsutsu3/linkify-it-py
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
#   - linkify-it-py is a pure Python library (PyPI: linkify-it-py) that
#     provides links recognition with full Unicode support. It is a Python
#     port of the JavaScript linkify-it library.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime dep: uc-micro-py.
#   - Upstream git tags use a 'v' prefix (e.g., v2.0.0).
#   - Tests: pytest test/ → run against test/test_apis.py and test/test_linkify.py.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="linkify-it-py"
PACKAGE_URL="https://github.com/tsutsu3/linkify-it-py"
NOARCH="true"

# Upstream git tags use a 'v' prefix (e.g., v2.0.0)
PACKAGE_VERSION="${1:-2.0.0}"
# PyPI install needs the bare version without 'v' (e.g., 2.0.0)
PYPI_VERSION="${PACKAGE_VERSION#v}"
pre_clone(){
    # Ensure PACKAGE_VERSION carries the 'v' prefix for git checkout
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
# Installs extra test dependencies then runs the upstream pytest suite.
# Tests live under test/test_*.py (test_apis.py, test_linkify.py).
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install coverage pytest-cov uc-micro-py
    log_info "Running linkify-it-py test suite..."
    pytest test/ -v
    log_info "linkify-it-py test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
