#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libsodium
# Version       : 1.0.18-RELEASE
# Source repo   : https://github.com/jedisct1/libsodium
# Tested on     : UBI 9.6
# Language      : Python
# Script License: BSD-3-Clause
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="libsodium"
PACKAGE_VERSION="${1:-1.0.18-RELEASE}"
PACKAGE_URL="https://github.com/jedisct1/libsodium.git"
CLONE_DIR="libsodium"

PROVIDES_ARTIFACT="libsodium"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkgconfig python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make autoconf automake libtool pkg-config python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkg-config python3-devel python3-pip"

LICENSE_SPDX="ISC"
BUILD_SYSTEM="autoconf"
CONFIGURE_OPTS="--enable-shared --disable-static"

custom_test_command() {
    local a l
    a="$(artifact_dir "$PROVIDES_ARTIFACT" "$ARTIFACT_VERSION")"
    source "$a/env.sh"
    make check || return 1
    l="$a/lib"
    [[ ! -d "$l" && -d "$a/lib64" ]] && l="$a/lib64"
    ${CC:-gcc} "$SCRIPT_DIR/libsodium_smoke.c" \
        -I"$a/include" -L"$l" -Wl,-rpath,"$l" \
        -lsodium -o /tmp/libsodium_smoke || return 1
    /tmp/libsodium_smoke || return 1
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
