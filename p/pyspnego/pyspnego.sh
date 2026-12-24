#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pyspnego
# Version       : v0.9.2
# Source repo   : https://github.com/jborean93/pyspnego
# Tested on     : UBI:9.6
# Language      : Python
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
#   - pyspnego (package name: spnego) is a pure Python library for SPNEGO
#     (Negotiate), NTLM, Kerberos, and CredSSP authentication. Also includes
#     a packet parser for decoding raw NTLM/SPNEGO/Kerberos tokens.
#   - Tags use a "v" prefix e.g. "v0.9.2".
#   - Build: python -m build . --wheel (flit/hatchling PEP 517 backend).
#   - Tests: pytest — all test files use test_*.py naming, template default
#     discovery applies. pytest-asyncio, cryptography, and pytest-mock are
#     the only extra deps (pytest itself is provided by the template).
#     - Expected: 559 passed, 110 skipped, 3 errors on Python 3.11 / 3.12.
#     - 110 skips: Windows-only SSPI tests, Kerberos tests requiring k5test,
#       GSSAPI-dependent tests — all expected on Linux CI.
#     - 3 errors: fixture 'mocker' not found in test_gss.py and test_ntlm.py;
#       resolved by installing pytest-mock.
#     - CryptographyDeprecationWarning for ARC4 (cryptography >= 43) is an
#       upstream issue and does not affect test results.
#   - Test deps: pytest-asyncio, cryptography, pytest-mock.
#   - Tracking issue: LOZPY-267
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="pyspnego"
PACKAGE_VERSION="${1:-v0.9.2}"
PACKAGE_URL="https://github.com/jborean93/pyspnego"
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_build
# Installs the build backend before python -m build runs.
# =============================================================================
pre_build() {
    log_info "Installing build backend..."
    pip install "setuptools>=60,<80" wheel build flit-core
}

# =============================================================================
# CALLBACK: pre_test
# pytest-asyncio, cryptography, and pytest-mock are required by the test
# suite. pytest itself is already installed by the template.
# =============================================================================
pre_test() {
    pip install pytest-asyncio cryptography pytest-mock
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
