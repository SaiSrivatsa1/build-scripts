#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : kiwisolver
# Version       : 1.4.8
# Source repo   : https://github.com/nucleic/kiwi
# Tested on     : UBI:9.6
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="kiwisolver"
KIWISOLVER_REQUESTED_VERSION="${1:-1.4.8}"
PACKAGE_VERSION="${KIWISOLVER_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/nucleic/kiwi.git"
CLONE_DIR="kiwi"
PYPI_NAME="kiwisolver"

RH_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"

SETUPTOOLS_VERSION=">=61.2"
LICENSE_SPDX="BSD-3-Clause"

pre_clone() {
    PACKAGE_VERSION="${KIWISOLVER_REQUESTED_VERSION#v}"
    export PACKAGE_VERSION
}

pre_build() {
    pip install "setuptools_scm[toml]>=3.4.3" "cppy>=1.3.0"
}

custom_test_command() {
    local tests_source="$(pwd)/py"
    [[ -d "${tests_source}/tests" ]] || { log_error "Required upstream tests are missing"; return 1; }
    (cd /tmp && python -I "${SCRIPT_DIR}/installed_tests.py" kiwisolver \
        "${KIWISOLVER_REQUESTED_VERSION#v}" "${tests_source}" "${OUTPUT_DIR}")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
