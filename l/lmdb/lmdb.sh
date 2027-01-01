#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : lmdb
# Version       : 0.9.29
# Source repo   : https://github.com/LMDB/lmdb
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : C
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds the native Lightning Memory-Mapped Database library and headers.
#   - Packages the C library as a Python wheel; this is not the Python LMDB binding.
#   - Runs the upstream libraries/liblmdb make test target.
#   - Upstream license: OLDAP-2.8.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="lmdb"
PACKAGE_VERSION="${1:-0.9.29}"
[[ "${PACKAGE_VERSION}" == "0.9.29" || "${PACKAGE_VERSION}" == "LMDB_0.9.29" ]] || exit 64
PACKAGE_URL="https://github.com/LMDB/lmdb"
CLONE_DIR="lmdb"
NOARCH=false
BUILD_WHEEL=false # custom_install builds once; no post-test rebuild.
LICENSE_SPDX="OLDAP-2.8"
RH_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""
pre_clone() { PACKAGE_VERSION="LMDB_0.9.29"; export PACKAGE_VERSION; }
pre_build() {
    [[ "$(git rev-parse HEAD)" == "8ad7be2510414b9506ec9f9e24f24d04d9b04a1a" ]] || return 1
    python -m pip install 'setuptools>=68,<81' 'wheel>=0.41,<0.46' 'build>=1,<2' 'packaging>=23'
}
custom_install() {
    make -C libraries/liblmdb -j2 || return 1
    make -C libraries/liblmdb install prefix="${PWD}/native-install" || return 1
    python "${SCRIPT_DIR}/package_native.py"
}
custom_test_command() {
    python "${SCRIPT_DIR}/run_native_tests.py" "${OUTPUT_DIR}"
}
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
