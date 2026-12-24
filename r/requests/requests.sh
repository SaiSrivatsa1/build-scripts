#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : requests
# Version       : 2.32.3
# Source repo   : https://github.com/psf/requests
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
#   - requests is a pure Python HTTP library (PyPI: requests) that makes
#     HTTP/1.1 requests simple and elegant.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: charset-normalizer, idna, urllib3, certifi.
#   - Test deps: pytest-mock, chardet<7 (optional dep for test_packages.py).
#     chardet is pinned to <7 because 7.x switched to a C extension with no
#     ppc64le binary wheel; 6.x (py3-none-any) installs on all platforms.
#     pytest-httpbin is NOT used: it pulls in httpbin which depends on
#     brotlicffi — no binary wheel for ppc64le on Python 3.13/3.14, causing
#     install failures. test_requests.py and test_lowlevel.py (the only files
#     needing httpbin fixtures) are excluded instead.
#   - Results: ~120 passed on Python 3.10 / 3.11 / 3.12 / 3.13 / 3.14.
#   - Tags use a "v" prefix e.g. "v2.32.3".
#   - Tracking issue: LOZPY-97
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="requests"
PACKAGE_URL="https://github.com/psf/requests"
NOARCH="true"
PACKAGE_VERSION="${1:-v2.32.3}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_clone
# Normalises PACKAGE_VERSION: upstream tags are prefixed with 'v' (e.g.,
# v2.32.3); if the caller passes "2.32.3" without the prefix, add it so
# clone_repository can resolve the correct git tag.
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" != v* ]]; then
        PACKAGE_VERSION="v${PACKAGE_VERSION}"
    fi
}

# =============================================================================
# CALLBACK: pre_test
# pytest-mock is required by the test suite.
# chardet is required by test_packages.py::test_can_access_chardet_attribute
# (chardet is an optional dep of requests, not auto-installed).
# Runtime deps (charset-normalizer, idna, urllib3, certifi) are pulled in
# automatically as install_requires when requests is installed from PyPI.
# =============================================================================
pre_test() {
    pip install pytest-mock "chardet<7"
}

# =============================================================================
# CALLBACK: custom_test_command
# test_requests.py and test_lowlevel.py require the pytest-httpbin plugin
# (a local httpbin server). Without it pytest raises a collection-time fixture
# error (exit code 4, not just a test failure), so those files must be
# explicitly excluded. All remaining test files run cleanly without any
# external network dependency.
# =============================================================================
custom_test_command() {
    pytest tests/ \
        --ignore=tests/test_requests.py \
        --ignore=tests/test_lowlevel.py
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
