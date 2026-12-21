#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : setuptools-scm
# Version       : v8.3.1
# Source repo   : https://github.com/pypa/setuptools-scm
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
#   - Pure-Python library from pypa, no compiled extension
#   - Built by the in-tree PEP 517 backend under ./
#   - Published noarch wheel installed via NOARCH, not rebuilt
#   - No extra system packages needed (container toolchain suffices)
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="setuptools-scm"
PACKAGE_VERSION="${1:-v8.3.1}"
PACKAGE_URL="https://github.com/pypa/setuptools-scm"

# OPTIONAL: Build configuration
# Upstream publishes noarch wheels for every Python in the matrix at 8.3.1,
# so there is nothing to build: python.sh installs the wheel and tests it.
NOARCH="true"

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
#   testing/conftest.py imports typing_extensions below 3.11 and
# testing/test_integration.py runs `python -m build`
pre_test() {
    pip install build typing-extensions
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
