#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : websockets
# Version       : 16.0
# Source repo   : https://github.com/python-websockets/websockets.git
# Language      : Python
# Tested on     : UBI:9.6
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="websockets"
PACKAGE_VERSION="${1:-16.0}"
PACKAGE_URL="https://github.com/python-websockets/websockets.git"
PYPI_NAME="websockets"
PYPI_VERSION="${PACKAGE_VERSION#v}"

NOARCH="true"
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
