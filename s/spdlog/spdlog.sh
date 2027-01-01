#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : spdlog
# Version       : 1.11.0
# Source repo   : https://github.com/gabime/spdlog
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : C++
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - C++ logging library packaged with native shared libraries and headers.
#   - Uses the bundled fmt library and CMake build system.
#   - Runs upstream compiled-library and header-only CTest targets.
#   - Upstream license: MIT.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="spdlog"
PACKAGE_VERSION="${1:-1.11.0}"
[[ "${PACKAGE_VERSION}" == "1.11.0" || "${PACKAGE_VERSION}" == "v1.11.0" ]] || exit 64
PACKAGE_URL="https://github.com/gabime/spdlog"
CLONE_DIR="spdlog"
NOARCH=false
BUILD_WHEEL=false # custom_install builds once; no post-test rebuild.
LICENSE_SPDX="MIT"
RH_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""
pre_clone() { PACKAGE_VERSION="v1.11.0"; export PACKAGE_VERSION; }
pre_build() {
    [[ "$(git rev-parse HEAD)" == "ad0e89cbfb4d0c1ce4d097e134eb7be67baebb36" ]] || return 1
    python -m pip install 'setuptools>=68,<81' 'wheel>=0.41,<0.46' 'build>=1,<2' 'packaging>=23'
}
custom_install() {
    /usr/bin/cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="${PWD}/native-install" -DCMAKE_INSTALL_LIBDIR=lib -DBUILD_SHARED_LIBS=ON -DSPDLOG_BUILD_SHARED=ON -DSPDLOG_BUILD_TESTS=ON -DSPDLOG_BUILD_TESTS_HO=ON || return 1
    /usr/bin/cmake --build build --parallel 2 || return 1
    /usr/bin/cmake --install build || return 1
    python "${SCRIPT_DIR}/package_native.py"
}
custom_test_command() {
    python "${SCRIPT_DIR}/run_native_tests.py" "${OUTPUT_DIR}"
}
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
