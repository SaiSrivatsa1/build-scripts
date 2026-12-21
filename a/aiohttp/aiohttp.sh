#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aiohttp
# Version       : v3.11.16
# Source repo   : https://github.com/aio-libs/aiohttp
# Tested on     : UBI:9.6
# Language      : Python
# Travis-Check  : True
# Script License: Apache License, Version 2 or later
# Maintainer    : Purva Kale <purva.kale1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to v3.11.16, overridable as $1
# =============================================================================
PACKAGE_NAME="aiohttp"
PACKAGE_VERSION="${1:-v3.11.16}"
PACKAGE_URL="https://github.com/aio-libs/aiohttp"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building aiohttp
# =============================================================================
RH_DEP_PKGS="git gcc gcc-c++ make sqlite sqlite-devel nodejs npm python3 python3-pip python3-devel"
DEB_DEP_PKGS="git gcc g++ make libsqlite3-dev nodejs npm python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make sqlite3-devel nodejs npm python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_build
# Install Cython and generate C/llhttp sources before the build step
# =============================================================================
pre_build() {
    pip install cython
    pip install -r requirements/cython.txt

    echo "Initializing git submodules..."
    git submodule update --init --recursive

    echo "Generating C files from Cython sources..."
    make cythonize-nodeps PYTHON=python
    make generate-llhttp PYTHON=python
python setup.py build_ext --inplace

}

# =============================================================================
# CALLBACK: pre_test
# Install pinned test dependencies before the test phase
# =============================================================================

pre_test() {
    pip install \
        -r requirements/test.txt
}


custom_test_command() {
    python -m pytest --import-mode=importlib
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
