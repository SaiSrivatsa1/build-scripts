#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : isodate
# Version       : 0.6.1
# Source repo   : https://github.com/gweis/isodate
# Language      : Python
# Tested on     : UBI:9.6
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# NOARCH installs the requested release from PyPI through the Python template.
# Default template test discovery is enabled; no separate wheel verification.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="isodate"
PACKAGE_VERSION="${1:-0.6.1}"
PACKAGE_URL="https://github.com/gweis/isodate"
PYPI_NAME="isodate"
PYPI_VERSION="${PACKAGE_VERSION#v}"

NOARCH="true"
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
