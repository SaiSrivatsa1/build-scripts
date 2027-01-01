#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : jpeg
# Version       : 9e
# Source repo   : https://github.com/libjpeg-turbo/libjpeg-turbo (IJG jpeg-9e tag)
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="jpeg"
JPEG_REQUESTED_VERSION="${1:-9e}"
PACKAGE_VERSION="${JPEG_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/libjpeg-turbo/libjpeg-turbo.git"
CLONE_DIR="jpeg"

PROVIDES_ARTIFACT="jpeg"
ARTIFACT_VERSION="${JPEG_REQUESTED_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkgconfig python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make autoconf automake libtool pkg-config python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkg-config python3-devel python3-pip"

LICENSE_SPDX="IJG"
BUILD_SYSTEM="autoconf"
CONFIGURE_OPTS="--enable-shared --disable-static"

pre_clone() {
    PACKAGE_VERSION="jpeg-${JPEG_REQUESTED_VERSION#v}"
    export PACKAGE_VERSION
}

custom_test_command() {
    local artifact_dir lib_dir
    artifact_dir="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    # shellcheck source=/dev/null
    source "${artifact_dir}/env.sh"

    local statuses
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    git rev-parse HEAD > "${OUTPUT_DIR}/native-tests/source-commit.txt" || return 1
    make test 2>&1 | tee "${OUTPUT_DIR}/native-tests/make-check.log"
    statuses=("${PIPESTATUS[@]}")
    [[ ${statuses[0]} -eq 0 && ${statuses[1]} -eq 0 ]] || return 1

    lib_dir="${artifact_dir}/lib"
    if [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]]; then
        lib_dir="${artifact_dir}/lib64"
    fi

    ${CC:-gcc} "${SCRIPT_DIR}/jpeg_smoke.c" \
        -I"${artifact_dir}/include" -L"${lib_dir}" -Wl,-rpath,"${lib_dir}" \
        -ljpeg -o /tmp/jpeg_smoke || return 1
    /tmp/jpeg_smoke || return 1
}

# IJG's license is in README; 9e is encoded as 9.post5 in wheel metadata.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
NATIVE_WHEEL_LICENSE_FILES="README"
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
