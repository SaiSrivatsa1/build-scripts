#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : send2trash
# Version       : 1.8.2
# Source repo   : https://github.com/hsoft/send2trash
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="send2trash"
PACKAGE_VERSION="${1:-1.8.2}"
PACKAGE_URL="https://github.com/hsoft/send2trash"
PYPI_NAME="Send2Trash"
PYPI_VERSION="${PACKAGE_VERSION#v}"

NOARCH="true"
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
