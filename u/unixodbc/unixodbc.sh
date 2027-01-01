#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : unixodbc
# Version       : 2.3.11
# Source repo   : https://github.com/lurcher/unixODBC
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : C
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds the checksum-verified 2.3.11 release archive with bundled libltdl.
#   - Packages the native driver manager and headers in a Python wheel; no Python bindings.
#   - Runs make check and a compiled ODBC handle smoke test; no live database integration.
#   - make check does not establish an upstream test count; library license: LGPL-2.1-or-later.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="unixodbc"
PACKAGE_VERSION="${1:-2.3.11}"
[[ "${PACKAGE_VERSION}" == "2.3.11" ]] || exit 64
PACKAGE_URL="https://www.unixodbc.org/unixODBC-2.3.11.tar.gz"
CLONE_DIR="unixodbc"
NOARCH=false
BUILD_WHEEL=false
LICENSE_SPDX="LGPL-2.1-or-later"
RH_DEP_PKGS="gcc gcc-c++ make curl gzip tar python3-devel python3-pip"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""
release_source() {
    local source archive
    source="$(mktemp -d)" || return 1
    archive="${source}/package.tar.gz"
    curl --fail --location --silent --show-error --retry 3 --output "${archive}" 'https://www.unixodbc.org/unixODBC-2.3.11.tar.gz' || return 1
    echo 'd9e55c8e7118347e3c66c87338856dad1516b490fb7c756c1562a2c267c73b5c  '"${archive}" | sha256sum --check || return 1
    mkdir "${source}/unpacked" || return 1
    tar xzf "${archive}" -C "${source}/unpacked" --strip-components=1 || return 1
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    echo 'd9e55c8e7118347e3c66c87338856dad1516b490fb7c756c1562a2c267c73b5c' > "${OUTPUT_DIR}/native-tests/source-sha256"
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
