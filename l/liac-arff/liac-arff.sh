#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : liac-arff
# Version       : 2.5.0
# Source repo   : https://github.com/renatopp/liac-arff
# Tested on     : RHEL:9.8 (s390x); Python 3.10-3.14
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Installs the assigned source-only ARFF reader/writer release from PyPI.
#   - Updates a removed unittest regex assertion alias without changing assertions.
#   - Runs the upstream test suite through the shared Python template.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="liac-arff"
PACKAGE_VERSION="${1:-v2.5.0}"
PACKAGE_URL="https://github.com/renatopp/liac-arff"
PYPI_NAME="liac-arff"
PYPI_VERSION="${PACKAGE_VERSION#v}"
PACKAGE_VERSION="v${PYPI_VERSION}"

NOARCH="true"
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

pre_test() {
    git apply "${SCRIPT_DIR}/unittest-regex.patch"
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
