#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : brotli
# Version       : v1.0.9
# Source repo   : https://github.com/google/brotli
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="brotli"
PACKAGE_VERSION="${1:-v1.0.9}"
PACKAGE_URL="https://github.com/google/brotli"

NOARCH="true"

RH_DEP_PKGS="git python3-devel python3-pip gcc gcc-c++ cmake"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv build-essential cmake"
SLES_DEP_PKGS="git python3-devel python3-pip gcc gcc-c++ cmake"

custom_test_command() {
    cd "/workspace/${PACKAGE_NAME}"
    pytest
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
