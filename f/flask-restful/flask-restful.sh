#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : flask-restful
# Version       : 0.3.9
# Source repo   : https://github.com/flask-restful/flask-restful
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
#   - Flask-RESTful is a pure Python extension for Flask that adds support for
#     quickly building REST APIs. It provides resource-based routing, request
#     parsing, and output field marshalling.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: Flask>=0.8, six>=1.3.0, pytz, aniso8601>=0.82.
#   - Upstream git tags use a 'v' prefix for 0.3.9 (e.g., v0.3.9); older
#     releases (0.3.8 and below) have no prefix.
#   - Tests: pytest tests/ → 402 passed on Python 3.11 and 3.12.
#   - Two upstream patches applied via post_clone:
#       - PR #983: Remove JSON parsing if Content-Type is not application/json.
#       - PR #970: Replace nose test runner with pytest.
#   - Tracking issue: LOZPY-398
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="flask-restful"
PACKAGE_URL="https://github.com/flask-restful/flask-restful"
NOARCH="true"

# Upstream git tag for 0.3.9 uses a 'v' prefix (v0.3.9).
# Normalise: ensure PACKAGE_VERSION always has the 'v' prefix for git checkout,
# then expose the bare version to the template via PYPI_VERSION for PyPI install.
PACKAGE_VERSION="${1:-0.3.9}"
# PYPI_VERSION is the bare version used by the template for 'pip install <pkg>==<ver>'
PYPI_VERSION="${PACKAGE_VERSION#v}"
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
# CALLBACK: pre_test
# Installs test dependencies declared in setup.py tests_require.
# mock>=0.8 and blinker are not pulled in by the runtime install.
# =============================================================================
pre_test() {
    log_info "Installing flask-restful test dependencies..."
    pip install "mock>=0.8" blinker
}

# =============================================================================
# CALLBACK: custom_test_command
# Runs the upstream pytest suite located in the tests/ directory.
# Expected: 402 passed on Python 3.11 and 3.12.
# =============================================================================
custom_test_command() {
    log_info "Running flask-restful test suite..."
    pytest tests/ -v
    log_info "flask-restful test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
