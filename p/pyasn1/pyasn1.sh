#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pyasn1
# Version       : 0.6.1
# Source repo   : https://github.com/pyasn1/pyasn1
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
#   - pyasn1 is a pure-Python implementation of ASN.1 types and DER/BER/CER
#     codecs (X.208), widely used in cryptography and network protocol libraries.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags are prefixed with 'v' (e.g., v0.6.1).
#   - Tests: pytest tests/ → 1179 passed on Python 3.12.
#     Test files are nested up to three levels deep (tests/codec/ber/test_*.py),
#     so the template default glob (*/test_*.py) would miss them.
#     custom_test_command() runs pytest tests/ explicitly to cover all levels.
#     No extra test dependencies beyond pytest (installed by template).
#   - Tracking issue: LOZPY-76
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="pyasn1"
PACKAGE_URL="https://github.com/pyasn1/pyasn1"
NOARCH="true"

# Upstream git tags are prefixed with 'v' (e.g., v0.6.1)
PACKAGE_VERSION="${1:-0.6.1}"
if [[ "${PACKAGE_VERSION}" != v* ]]; then
    PACKAGE_VERSION="v${PACKAGE_VERSION}"
fi

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Tests are nested up to three levels deep (tests/codec/ber/test_*.py etc.),
# so the template default glob (*/test_*.py, one level) misses them.
# Running pytest tests/ directly covers all sub-directories.
# Expected: 1179 passed on Python 3.12.
# =============================================================================
custom_test_command() {
    log_info "Running pyasn1 test suite..."
    pytest tests/ -v
    log_info "pyasn1 test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
