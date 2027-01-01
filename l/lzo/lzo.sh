#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : lzo
# Version       : 2.1.0
# Source repo   : https://www.oberhumer.com/opensource/lzo/download/lzo-2.10.tar.gz
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : C
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds the checksum-verified upstream LZO 2.10 release as package version 2.1.0.
#   - Packages native libraries and headers in a Python wheel; no Python bindings.
#   - Runs upstream make check compression/decompression tests; upstream license: GPL-2.0-or-later.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="lzo"
PACKAGE_VERSION="${1:-2.1.0}"
[[ "${PACKAGE_VERSION}" == "2.1.0" ]] || exit 64
PACKAGE_URL="https://www.oberhumer.com/opensource/lzo/download/lzo-2.10.tar.gz"
CLONE_DIR="lzo"
NOARCH=false
BUILD_WHEEL=false
LICENSE_SPDX="GPL-2.0-or-later"
RH_DEP_PKGS="gcc gcc-c++ make curl gzip tar python3-devel python3-pip"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""
release_source() {
    local source archive
    source="$(mktemp -d)" || return 1
    archive="${source}/package.tar.gz"
    curl --fail --location --silent --show-error --retry 3 --output "${archive}" 'https://www.oberhumer.com/opensource/lzo/download/lzo-2.10.tar.gz' || return 1
    echo 'c0f892943208266f9b6543b3ae308fab6284c5c90e627931446fb49b4221a072  '"${archive}" | sha256sum --check || return 1
    mkdir "${source}/unpacked" || return 1
    tar xzf "${archive}" -C "${source}/unpacked" --strip-components=1 || return 1
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    echo 'c0f892943208266f9b6543b3ae308fab6284c5c90e627931446fb49b4221a072' > "${OUTPUT_DIR}/native-tests/source-sha256"
    cd "${source}/unpacked" || return 1
}
pre_clone() { clone_repository() { release_source || report_clone_fail; }; }

pre_build() {
    python -m pip install 'setuptools>=68,<81' 'wheel>=0.41,<0.46' 'build>=1,<2' 'packaging>=23'
}
custom_install() {
    ./configure --prefix="${PWD}/native-install" --libdir="${PWD}/native-install/lib" --enable-shared --disable-static || return 1
    make -j2 || return 1
    make install || return 1
    export LD_LIBRARY_PATH="${PWD}/native-install/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    python "${SCRIPT_DIR}/package_native.py"
}
custom_test_command() {
    python "${SCRIPT_DIR}/run_native_tests.py" "${OUTPUT_DIR}"
}
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
