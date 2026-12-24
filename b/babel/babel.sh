#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : babel
# Version       : v2.17.0
# Source repo   : https://github.com/python-babel/babel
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
#   - Babel is a pure Python library providing internationalization (i18n)
#     and localization (l10n) utilities for Python applications.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime dep: pytz>=2015.7 on Python < 3.9 (zoneinfo covers 3.9+).
#   - Upstream git tags use a 'v' prefix (e.g., v2.17.0).
#   - Tests: pytest → 6247 passed, 1106 skipped on Python 3.12.
#     Skips are expected: the large skip count in test_dates.py is due to
#     locale-parametrized tests that require the 'all_locales' marker,
#     which is not enabled by default in CI.
#   - Tracking issue: LOZPY-146
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="babel"
PACKAGE_URL="https://github.com/python-babel/babel"
NOARCH="true"

# Upstream git tags use a 'v' prefix (e.g., v2.17.0)
PACKAGE_VERSION="${1:-v2.17.0}"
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
# Installs test dependencies from the upstream [dev] extras and runs pytest.
# Expected: 6247 passed, 1106 skipped on Python 3.10+.
# The large skip count is expected — locale-parametrized tests in test_dates.py
# require the 'all_locales' marker which is not activated in CI by default.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install "pytest>=6.0" "freezegun~=1.0" "jinja2>=3.0" pytest-cov pytz setuptools

    log_info "Running babel test suite..."
    pytest tests/ -v
    log_info "babel test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
