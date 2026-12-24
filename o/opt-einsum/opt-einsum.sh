#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : opt-einsum
# Version       : v3.4.0
# Source repo   : https://github.com/dgasmith/opt_einsum
# Tested on     : UBI:9.8
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Sai-Sindhuri-Avulamanda <Sai.Sindhuri.Avulamanda@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - Pure-Python library from dgasmith, no compiled extension
#   - Published noarch wheel installed via NOARCH, not rebuilt
#   - No extra system packages needed (container toolchain suffices)
#   - Custom callbacks: pre_test
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="opt-einsum"
PACKAGE_VERSION="${1:-v3.4.0}"
PACKAGE_URL="https://github.com/dgasmith/opt_einsum"

# OPTIONAL: Build configuration
# Upstream publishes noarch wheels for every Python in the matrix at 3.4.0,
# so there is nothing to build: python.sh installs the wheel and tests it.
NOARCH="true"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: pre_test: installs test prerequisites
pre_test() {
    pip install pytest numpy
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
