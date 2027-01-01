#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : zstandard
# Version       : 0.23.0
# Source repo   : https://github.com/indygreg/python-zstandard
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
#   - Python bindings for the Zstandard (zstd) compression library; ships a C extension
#   - cffi version is gated: >=1.16.0 on Python <=3.12, ==1.17.0rc1 on Python >=3.13
#   - pyproject.toml requires setuptools<69.0.0 (stricter than the template's <70 pin)
#   - Tests set ZSTD_SLOW_TESTS=1; hypothesis is required at test time
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="zstandard"
PACKAGE_VERSION="${1:-0.23.0}"
PACKAGE_URL="https://github.com/indygreg/python-zstandard"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    # cffi is declared in [build-system].requires; install it before --no-isolation build
    if python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 13) else 1)'; then
        pip install "cffi==1.17.0rc1"
    else
        pip install "cffi>=1.16.0"
    fi
    # pyproject.toml requires setuptools<69.0.0, stricter than the template's <70 pin
    pip install "setuptools<69.0.0"
}

# CALLBACK: pre_test: installs test prerequisites
pre_test() {
    # Build the C extension in-place so pytest can import it directly from the tree
    python setup.py build_ext --inplace
    pip install hypothesis
}

# Top-level so it is visible to the custom_test_command subshell
export ZSTD_SLOW_TESTS=1

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
