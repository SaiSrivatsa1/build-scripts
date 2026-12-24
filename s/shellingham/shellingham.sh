#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : shellingham
# Version       : 1.5.4
# Source repo   : https://github.com/sarugaku/shellingham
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
#   - shellingham is a pure Python library (PyPI: shellingham) that detects
#     what shell the current Python executable is running in.
#   - Pure Python wheel (py2.py3-none-any) — NOARCH=true, installed from PyPI.
#   - No runtime dependencies.
#   - Upstream git tags have no 'v' prefix (e.g., 1.5.4).
#   - Tests: pytest → 1 passed on Python 3.11 and 3.12.
#     - test_posix.py uses the mocker fixture → requires pytest-mock.
#   - Tracking issue: LOZPY-564
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="shellingham"
PACKAGE_URL="https://github.com/sarugaku/shellingham"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 1.5.4)
PACKAGE_VERSION="${1:-1.5.4}"
# Strip leading 'v' if caller passes v1.5.4 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_test
# Installs pytest-mock, required by tests/test_posix.py (mocker fixture).
# pytest itself is installed by the template before this hook runs.
# =============================================================================
pre_test() {
    log_info "Installing test dependencies..."
    pip install pytest-mock
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
