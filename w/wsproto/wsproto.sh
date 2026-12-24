#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : wsproto
# Version       : 1.2.0
# Source repo   : https://github.com/python-hyper/wsproto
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
#   - Upstream publishes noarch wheels for all supported Python versions
#   - No build-system.requires beyond what the template pre-installs
#   - Pure-Python library from python-hyper, no compiled extension
#   - Published noarch wheel installed via NOARCH, not rebuilt
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="wsproto"
PACKAGE_VERSION="${1:-1.2.0}"
PACKAGE_URL="https://github.com/python-hyper/wsproto"

# OPTIONAL: Build configuration
# Upstream publishes noarch wheels for every Python in the matrix; pull from PyPI.
NOARCH="true"

# REQUIRED: Dependencies
RH_DEP_PKGS=""

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
