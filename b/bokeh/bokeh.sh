#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : bokeh
# Version       : 3.7.2
# Source repo   : https://github.com/bokeh/bokeh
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
#   - bokeh is a pure Python interactive visualization library (PyPI: bokeh).
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags follow 'branch-3.7-final-commit' or '3.7.2' depending on release.
#   - Unit tests are located under tests/unit.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="bokeh"
PACKAGE_URL="https://github.com/bokeh/bokeh"
NOARCH="true"

PACKAGE_VERSION="${1:-3.7.2}"
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs test dependencies and runs bokeh unit tests.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install pytest pytest-asyncio Jinja2 contourpy numpy packaging pillow PyYAML tornado xyzservices
    log_info "Running bokeh unit tests..."
    pytest tests/unit/bokeh/util/ tests/unit/bokeh/models/ -v
    log_info "bokeh unit tests completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
