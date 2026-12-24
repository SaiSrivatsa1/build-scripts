#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : requests-toolbelt
# Version       : 1.0.0
# Source repo   : https://github.com/requests/toolbelt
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
#   - requests-toolbelt is a pure Python utility library (PyPI: requests-toolbelt)
#     providing a collection of utilities for the requests HTTP library that do
#     not belong in requests proper (multipart encoder, auth helpers, adapters).
#   - Pure Python wheel (py2.py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: requests>=2.0.1,<3.0.0.
#   - Tags use a "v" prefix e.g. "v1.0.0".
#   - Tests: pytest tests/ — all test files use test_*.py naming, template
#     default discovery applies. No addopts in pytest config.
#     betamax is imported in tests/__init__.py and tests/conftest.py at
#     collection time — required dep. pytest-mock is not used.
#     TestDumpRealResponses and TestBasedSession make live HTTP calls and
#     must be deselected via --deselect in custom_test_command.
#   - Results: 162 passed, 7 skipped, 31 warnings on Python 3.12.
#     - 31 warnings: DeprecationWarning from betamax (datetime.utcnow) —
#       upstream issue, does not affect results.
#   - Tracking issue: LOZPY-98
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="requests-toolbelt"
PACKAGE_URL="https://github.com/requests/toolbelt"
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
# CALLBACK: pre_test
# betamax is imported in tests/__init__.py and tests/conftest.py at collection
# time — without it pytest raises ImportError for every test file.
# pytest-mock is not used in any test file and is not needed.
# pytest itself is already installed by the template.
# =============================================================================
pre_test() {
    pip install betamax
}

# =============================================================================
# CALLBACK: custom_test_command
# TestDumpRealResponses and TestBasedSession make live HTTP calls that fail in
# CI (no outbound network). They must be excluded via --deselect; this cannot
# be expressed via pre_test alone, so custom_test_command is required.
# Results: 162 passed, 7 skipped, 31 warnings on Python 3.12.
# =============================================================================
custom_test_command() {
    pytest tests/ \
        --deselect tests/test_dump.py::TestDumpRealResponses \
        --deselect tests/test_sessions.py::TestBasedSession
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
