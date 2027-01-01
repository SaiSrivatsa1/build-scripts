#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libuuid
# Version       : 2.32.1
# Source repo   : https://github.com/util-linux/util-linux
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="libuuid"
LIBUUID_REQUESTED_VERSION="${1:-2.32.1}"
PACKAGE_VERSION="${LIBUUID_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/util-linux/util-linux.git"
CLONE_DIR="util-linux"

PROVIDES_ARTIFACT="libuuid"
ARTIFACT_VERSION="${LIBUUID_REQUESTED_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkgconfig curl xz python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make autoconf automake libtool pkg-config curl xz-utils python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkg-config curl xz python3-devel python3-pip"

LICENSE_SPDX="BSD-3-Clause"
BUILD_SYSTEM="autoconf"
CONFIGURE_OPTS="--disable-all-programs --enable-libuuid --disable-static --enable-shared --without-python --disable-nls"
# Avoid intermittent/racy manpage install failure; copy required header in
# post_build for the native smoke test.
INSTALL_TARGET="install-exec"

pre_clone() {
    PACKAGE_VERSION="v${LIBUUID_REQUESTED_VERSION#v}"
    export PACKAGE_VERSION
}

post_clone() {
    # The Git checkout does not ship generated autotools files and util-linux
    # autogen.sh requires autopoint/gettext-devel, which is not available in
    # the UBI repositories. Replaced the checkout
    # with the official release tarball, which includes ./configure.
    if [[ ! -x ./configure ]]; then
        local release_version tarball tmpdir
        release_version="${LIBUUID_REQUESTED_VERSION#v}"
        tarball="util-linux-${release_version}.tar.xz"
        tmpdir="$(mktemp -d)"
        curl -fsSL "https://mirrors.edge.kernel.org/pub/linux/utils/util-linux/v2.32/${tarball}" -o "${tmpdir}/${tarball}"
        tar -xJf "${tmpdir}/${tarball}" -C "${tmpdir}"
        find . -mindepth 1 -maxdepth 1 -exec rm -rf {} +
        cp -a "${tmpdir}/util-linux-${release_version}/." .
        rm -rf "${tmpdir}"
    fi
}

post_build() {
    local artifact_dir
    artifact_dir="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    mkdir -p "${artifact_dir}/include/uuid"
    if [[ ! -f "${artifact_dir}/include/uuid/uuid.h" && -f libuuid/src/uuid.h ]]; then
        cp libuuid/src/uuid.h "${artifact_dir}/include/uuid/uuid.h"
    fi
    _build_native_payload_wheel || report_wheel_fail
}

custom_test_command() {
    local artifact_dir lib_dir
    artifact_dir="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    # shellcheck source=/dev/null
    source "${artifact_dir}/env.sh"
    # util-linux generates its libuuid test target in the top-level Makefile,
    # not in libuuid/. Enforce the upstream parser tests as well as the
    # installed-header/library check below.
    (cd "${SOURCE_DIR}" && make test_uuid_parser && ./test_uuid_parser) || return 1
    lib_dir="${artifact_dir}/lib"
    [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]] && lib_dir="${artifact_dir}/lib64"
    ${CC:-gcc} "${SCRIPT_DIR}/libuuid_smoke.c" \
        -I"${artifact_dir}/include" -L"${lib_dir}" -Wl,-rpath,"${lib_dir}" \
        -luuid -o /tmp/libuuid_smoke || return 1
    /tmp/libuuid_smoke || return 1
}

# Include the library-specific license as well as util-linux's top-level notices.
source "${SCRIPT_DIR}/build_native_wheel.sh"
NATIVE_WHEEL_LICENSE_FILES="libuuid/COPYING"
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
