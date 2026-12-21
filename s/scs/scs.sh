#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : scs
# Version       : 3.2.9
# Source repo   : https://github.com/bodono/scs-python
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
#   - Splitting Conic Solver with meson-python build backend and C extensions
#   - scs_source is a git submodule; must be initialized before meson configures
#   - meson-python and numpy are [build-system].requires and must be in pre_build()
#   - C library with Python bindings
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="scs"
PACKAGE_VERSION="${1:-3.2.9}"
PACKAGE_URL="https://github.com/bodono/scs-python"

# REQUIRED: Dependencies
RH_DEP_PKGS=""

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    git submodule update --init
    pip install "meson-python" "ninja" "numpy>=2.0.0" "scipy"
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    pytest test/
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
