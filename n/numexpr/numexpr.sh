#!/bin/bash -e

# -----------------------------------------------------------------------------
# Package       : numexpr
# Version       : v2.14.1
# Source repo   : https://github.com/pydata/numexpr
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License 2.0
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on the given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact the Maintainer of this script.
#
# Notes:
#   - NumExpr is a fast numerical expression evaluator for NumPy.
#   - The package is available on PyPI as "numexpr".
#   - NOARCH=true is used to install the package from PyPI.
#   - The upstream pytest test suite is executed.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="numexpr"
PACKAGE_VERSION="${1:-v2.14.1}"
PACKAGE_URL="https://github.com/pydata/numexpr"

NOARCH="true"

RH_DEP_PKGS="git python3-devel python3-pip gcc gcc-c++"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv build-essential"
SLES_DEP_PKGS="git python3-devel python3-pip gcc gcc-c++"

custom_test_command() {
    log_info "Running NumExpr upstream tests..."

    rm -rf /tmp/numexpr-tests
    cp -r /workspace/numexpr/numexpr/tests /tmp/numexpr-tests

    cd /tmp

    pytest /tmp/numexpr-tests
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
