#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : durationpy
# Version       : 0.10.0
# Source repo   : https://github.com/icholy/durationpy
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
#   - durationpy is a pure Python module for converting between datetime.timedelta
#     and Go's Duration strings (PyPI: durationpy).
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags use e.g. 0.10 or 0.10.0.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="durationpy"
PACKAGE_URL="https://github.com/icholy/durationpy"
NOARCH="true"

# Tag in git repository is '0.10'
PACKAGE_VERSION="${1:-0.10}"
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs pytest and runs the durationpy test suite.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install pytest
    log_info "Running durationpy test suite..."
    pytest test_durationpy.py -v || pytest -v
    log_info "durationpy test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
