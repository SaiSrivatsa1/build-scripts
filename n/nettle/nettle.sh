#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : nettle
# Version       : nettle_3.7.3_release_20210606
# Source repo   : https://github.com/gnutls/nettle
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : C
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Packages the native Nettle and Hogweed cryptographic libraries and headers.
#   - Requires GMP, Autotools and C build tools; runs upstream make check.
#   - The assigned release tag produces native library version 3.7.3.
#   - Upstream license: LGPL-3.0-or-later OR GPL-2.0-or-later.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="nettle"
PACKAGE_VERSION="${1:-nettle_3.7.3_release_20210606}"
[[ "${PACKAGE_VERSION}" == "nettle_3.7.3_release_20210606" || "${PACKAGE_VERSION}" == "nettle_3.7.3_release_20210606" ]] || exit 64
PACKAGE_URL="https://github.com/gnutls/nettle"
CLONE_DIR="nettle"
NOARCH=false
BUILD_WHEEL=false # custom_install builds once; no post-test rebuild.
LICENSE_SPDX="LGPL-3.0-or-later OR GPL-2.0-or-later"
RH_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip gmp-devel m4 autoconf automake"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""
pre_clone() { PACKAGE_VERSION="nettle_3.7.3_release_20210606"; export PACKAGE_VERSION; }
pre_build() {
    [[ "$(git rev-parse HEAD)" == "52bacacaf4339fd78289f58919732f1f35bea1c1" ]] || return 1
    python -m pip install 'setuptools>=68,<81' 'wheel>=0.41,<0.46' 'build>=1,<2' 'packaging>=23'
}
custom_install() {
    ./.bootstrap || return 1
    ./configure --prefix="${PWD}/native-install" --libdir="${PWD}/native-install/lib" --enable-shared --disable-static || return 1
    make -j2 || return 1
    make install || return 1
    python "${SCRIPT_DIR}/package_native.py"
}
custom_test_command() {
    python "${SCRIPT_DIR}/run_native_tests.py" "${OUTPUT_DIR}"
}
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
