#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : identify
# Version       : 2.6.10
# Source repo   : https://github.com/pre-commit/identify
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="identify"
PACKAGE_VERSION="${1:-v2.6.10}"
PACKAGE_URL="https://github.com/pre-commit/identify"
PYPI_NAME="identify"
PYPI_VERSION="${PACKAGE_VERSION#v}"
PACKAGE_VERSION="v${PYPI_VERSION}"

NOARCH="true"
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
