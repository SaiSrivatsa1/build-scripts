#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : requests-kerberos
# Version       : v0.15.0
# Source repo   : https://github.com/requests/requests-kerberos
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
#   - requests-kerberos is a pure Python library (PyPI: requests-kerberos)
#     that provides Kerberos/GSSAPI authentication support for the requests
#     HTTP library. It is backed by pyspnego for SPNEGO/NTLM/Kerberos auth.
#   - Pure Python wheel (py2.py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: requests>=1.1.0, cryptography>=1.3, pyspnego[kerberos].
#   - Tags use a "v" prefix e.g. "v0.15.0".
#   - Tests: pytest — all test files use test_*.py naming, template default
#     discovery applies. pytest-mock is the only extra dep (pytest itself is
#     provided by the template; pytest-timeout is not used).
#   - Results: 37 passed, 1 skipped on Python 3.11 / 3.12.
#     - 1 skip: test_functional_kerberos.py requires a live Kerberos server,
#       expected in CI environments.
#   - Tracking issue: LOZPY-446
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="requests-kerberos"
PACKAGE_URL="https://github.com/requests/requests-kerberos"
NOARCH="true"
PACKAGE_VERSION="${1:-v0.15.0}"

# =============================================================================
# REQUIRED: Dependencies
# krb5-devel: required by pyspnego[kerberos] to build GSSAPI/Kerberos bindings.
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip krb5-devel gcc"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv libkrb5-dev gcc"
SLES_DEP_PKGS="git python3 python3-devel python3-pip krb5-devel gcc"

# =============================================================================
# CALLBACK: pre_clone
# Normalises PACKAGE_VERSION: upstream tags are prefixed with 'v' (e.g.,
# v0.15.0); if the caller passes "0.15.0" without the prefix, add it so
# clone_repository can resolve the correct git tag.
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" != v* ]]; then
        PACKAGE_VERSION="v${PACKAGE_VERSION}"
    fi
}

# =============================================================================
# CALLBACK: pre_test
# pytest-mock is required by test_requests_kerberos.py (mocker fixture).
# pytest-timeout is not imported anywhere and is not needed.
# pytest itself is already installed by the template.
# =============================================================================
pre_test() {
    pip install pytest-mock
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
