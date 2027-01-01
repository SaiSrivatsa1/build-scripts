#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : utf8proc
# Version       : 2.6.1
# Source repo   : https://github.com/JuliaStrings/utf8proc
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : C
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds the native Unicode processing library and headers into a Python wheel.
#   - Requires CMake and checksum-verified Unicode 13 normalization/grapheme fixtures.
#   - Runs all nine upstream native CTests; upstream license: MIT.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="utf8proc"
PACKAGE_VERSION="${1:-2.6.1}"
[[ "${PACKAGE_VERSION}" == "2.6.1" || "${PACKAGE_VERSION}" == "v2.6.1" ]] || exit 64
PACKAGE_URL="https://github.com/JuliaStrings/utf8proc"
CLONE_DIR="utf8proc"
NOARCH=false
BUILD_WHEEL=false # custom_install builds once; no post-test rebuild.
LICENSE_SPDX="MIT"
RH_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""
pre_clone() { PACKAGE_VERSION="v2.6.1"; export PACKAGE_VERSION; }
pre_build() {
    [[ "$(git rev-parse HEAD)" == "3203baa7374d67132384e2830b2183c92351bffc" ]] || return 1
    python -m pip install 'setuptools>=68,<81' 'wheel>=0.41,<0.46' 'build>=1,<2' 'packaging>=23'
}
custom_install() {
    /usr/bin/cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="${PWD}/native-install" -DCMAKE_INSTALL_LIBDIR=lib -DBUILD_SHARED_LIBS=ON -DUTF8PROC_ENABLE_TESTING=ON -DUTF8PROC_INSTALL=ON || return 1
    # CTest resolves the Unicode fixtures relative to the build directory.
    mkdir -p build/data || return 1
    curl -fsSL --retry 3 "https://www.unicode.org/Public/13.0.0/ucd/NormalizationTest.txt" -o "build/data/NormalizationTest.txt" || return 1
    echo "d60ee55dd9169444652e48d337109cc814ecc59a9d3122eedddf7de388f2e01d  build/data/NormalizationTest.txt" | sha256sum -c - || return 1
    curl -fsSL --retry 3 "https://www.unicode.org/Public/13.0.0/ucd/auxiliary/GraphemeBreakTest.txt" -o "build/data/GraphemeBreakTest.txt" || return 1
    echo "32dfb37d21db530529a6ec3dc13d96f21f8e7c7faf7ff3db8a9760cd76cec81d  build/data/GraphemeBreakTest.txt" | sha256sum -c - || return 1
    /usr/bin/cmake --build build --parallel 2 || return 1
    /usr/bin/cmake --install build || return 1
    python "${SCRIPT_DIR}/package_native.py"
}
custom_test_command() {
    python "${SCRIPT_DIR}/run_native_tests.py" "${OUTPUT_DIR}"
}
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
