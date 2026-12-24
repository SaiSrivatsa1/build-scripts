#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : fonttools
# Version       : 4.57.0
# Source repo   : https://github.com/fonttools/fonttools
# Tested on     : UBI:9.6
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Build Scripts Team <build-scripts@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - Python library for manipulating font files (OpenType, TrueType, WOFF)
#   - Optional Cython extensions; without Cython the build falls back to pure Python
#   - No build-system.requires beyond what the template pre-installs (setuptools, build, wheel)
#   - Pure-Python library from fonttools, no compiled extension
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="fonttools"
PACKAGE_VERSION="${1:-4.57.0}"
PACKAGE_URL="https://github.com/fonttools/fonttools"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# CALLBACK: pre_test
#   to build on s390x due to setuptools_scm incompatibility, which aborts the
# requirements.txt install before fs is installed
pre_test() {
    pip install fs==2.4.16
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
