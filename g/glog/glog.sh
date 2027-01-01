#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : glog
# Version       : 0.5.0
# Source repo   : https://github.com/google/glog
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : C++
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - C++ logging library packaged with native shared libraries and headers.
#   - Requires GCC/G++, CMake and Python wheel-build tools; no Python bindings.
#   - Runs upstream native CTests with optional gflags integration disabled.
#   - Upstream license: BSD-3-Clause.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="glog"
PACKAGE_VERSION="${1:-0.5.0}"
[[ "${PACKAGE_VERSION}" == "0.5.0" || "${PACKAGE_VERSION}" == "v0.5.0" ]] || exit 64
PACKAGE_URL="https://github.com/google/glog"
CLONE_DIR="glog"
NOARCH=false
BUILD_WHEEL=false
LICENSE_SPDX="BSD-3-Clause"
export AUDITWHEEL_PLAT="${AUDITWHEEL_PLAT:-manylinux_2_34_s390x}"
RH_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

pre_clone() {
    PACKAGE_VERSION="v0.5.0"
    export PACKAGE_VERSION
}

pre_build() {
    [[ "$(git rev-parse HEAD)" == "8f9ccfe770add9e4c64e9b25c102658e3c763b73" ]] || return 1
    python -m pip install \
        'setuptools>=68,<81' \
        'wheel>=0.41,<0.46' \
        'build>=1,<2' \
        'packaging>=23'
}

custom_install() {
    /usr/bin/cmake -S . -B build \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="${PWD}/native-install" \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DBUILD_SHARED_LIBS=ON \
        -DBUILD_TESTING=ON \
        -DWITH_GFLAGS=OFF || return 1
    /usr/bin/cmake --build build --parallel 2 || return 1
    /usr/bin/cmake --install build || return 1
    python "${SCRIPT_DIR}/package_native.py"
}

custom_test_command() {
    python "${SCRIPT_DIR}/run_native_tests.py" "${OUTPUT_DIR}"
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
