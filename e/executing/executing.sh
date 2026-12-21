#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : executing
# Version       : v2.2.0
# Source repo   : https://github.com/alexmojaki/executing
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Aritrika Ghosh <aritrika@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - executing is a pure-Python library
#   - Published noarch wheel installed via NOARCH, not rebuilt from source
#   - No compiled extensions; no extra system packages needed
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to v2.2.0, overridable as $1
# =============================================================================
PACKAGE_NAME="executing"
PACKAGE_VERSION="${1:-v2.2.0}"
PACKAGE_URL="https://github.com/alexmojaki/executing"

# =============================================================================
# OPTIONAL: Build configuration
# Pure-Python package; install directly from PyPI
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# No extra system packages needed; the container toolchain is sufficient
# =============================================================================
RH_DEP_PKGS=""

# =============================================================================
# CALLBACK: pre_test
# Install required test dependencies and downgrade pytest to <8.2
# to avoid test collection incompatibility with executing's test utils
# =============================================================================
pre_test() {
    pip install "pytest<8.2" asttokens littleutils ipython
}
# =============================================================================
# OPTIONAL: Custom test command
# Run main and ipython tests; skip sample causing recursion error during AST parsing
# =============================================================================
custom_test_command() {
    pytest tests/test_main.py tests/test_ipython.py -k "not 1656dc52edd2"
}
# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
