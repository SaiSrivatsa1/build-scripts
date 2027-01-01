#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : leather
# Version       : 0.3.4
# Source repo   : https://github.com/wireservice/leather
# Tested on     : RHEL:9.8 (s390x); Python 3.10-3.14
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Installs the assigned NOARCH release from PyPI through the Python template.
#   - Requires lxml and cssselect plus libxml2/libxslt development packages for tests.
#   - Runs the upstream test suite through the shared Python template.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="leather"
PACKAGE_VERSION="${1:-0.3.4}"
PACKAGE_URL="https://github.com/wireservice/leather"
PYPI_NAME="leather"
PYPI_VERSION="${PACKAGE_VERSION#v}"

NOARCH="true"
RH_DEP_PKGS="libxml2-devel libxslt-devel"
DEB_DEP_PKGS="libxml2-dev libxslt1-dev"
SLES_DEP_PKGS="libxml2-devel libxslt-devel"

pre_test() {
    python -m pip install lxml cssselect
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
