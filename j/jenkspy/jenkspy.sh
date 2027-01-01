#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : jenkspy
# Version       : 0.4.1
# Source repo   : https://github.com/mthh/jenkspy
# Tested on     : UBI:9.6
# Language      : Python/Cython
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="jenkspy"
PACKAGE_VERSION="${1:-0.4.1}"
PACKAGE_URL="https://github.com/mthh/jenkspy.git"
CLONE_DIR="jenkspy"

RH_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"

LICENSE_SPDX="MIT"

pre_build() {
    python -m pip install "Cython>=3.1.0,<4.0.0" numpy
}

pre_test() {
    python -m pip install numpy pytest
}

custom_test_command() {
    local repo_dir="$(pwd)"
    (cd /tmp && python -I "${SCRIPT_DIR}/installed_tests.py" jenkspy \
        "${PACKAGE_VERSION#v}" "${repo_dir}" "${OUTPUT_DIR}")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
