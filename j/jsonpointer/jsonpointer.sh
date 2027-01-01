#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : jsonpointer
# Version       : 3.0.0
# Source repo   : https://github.com/stefankoegl/python-json-pointer
# Tested on     : RHEL:9.8 (s390x); Python 3.10-3.14
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Installs the assigned NOARCH release from PyPI through the Python template.
#   - Explicitly discovers the upstream unittest suite in the top-level tests.py.
#   - No separate installed-wheel verification is run by this recipe.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="jsonpointer"
PACKAGE_VERSION="${1:-v3.0.0}"
PACKAGE_URL="https://github.com/stefankoegl/python-json-pointer"
PYPI_NAME="jsonpointer"
PYPI_VERSION="${PACKAGE_VERSION#v}"
PACKAGE_VERSION="v${PYPI_VERSION}"

NOARCH="true"
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# Upstream ships its unittest suite in the top-level tests.py module.
pre_test() {
    export PYTEST_ADDOPTS="tests.py ${PYTEST_ADDOPTS:-}"
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
