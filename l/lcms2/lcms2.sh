#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : lcms2
# Version       : 2.12
# Source repo   : https://github.com/mm2/Little-CMS
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Little CMS color-management library packaged as a native Python wheel.
#   - Builds shared libraries with Autotools and includes development headers.
#   - Runs native tests; exact wheels also have separate recorded verification.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="lcms2"
LCMS2_REQUESTED_VERSION="${1:-2.12}"
PACKAGE_VERSION="${LCMS2_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/mm2/Little-CMS.git"
CLONE_DIR="lcms2"

PROVIDES_ARTIFACT="lcms2"
ARTIFACT_VERSION="${LCMS2_REQUESTED_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkgconfig python3-devel python3-pip zlib-devel libjpeg-turbo-devel libtiff-devel"
DEB_DEP_PKGS="git gcc g++ make autoconf automake libtool pkg-config python3-dev python3-pip python3-venv zlib1g-dev libjpeg-dev libtiff-dev"
SLES_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkg-config python3-devel python3-pip zlib-devel libjpeg-devel libtiff-devel"

LICENSE_SPDX="MIT"
BUILD_SYSTEM="autoconf"
CONFIGURE_OPTS="--enable-shared --disable-static"

pre_clone() {
    PACKAGE_VERSION="${LCMS2_REQUESTED_VERSION#v}"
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
    make check 2>&1 | tee "${OUTPUT_DIR}/native-tests/make-check.log"
    statuses=("${PIPESTATUS[@]}")
    [[ ${statuses[0]} -eq 0 && ${statuses[1]} -eq 0 ]] || return 1

    lib_dir="${artifact_dir}/lib"
    if [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]]; then
        lib_dir="${artifact_dir}/lib64"
    fi

    ${CC:-gcc} "${SCRIPT_DIR}/lcms2_smoke.c" \
        -I"${artifact_dir}/include" -L"${lib_dir}" -Wl,-rpath,"${lib_dir}" \
        -llcms2 -o /tmp/lcms2_smoke || return 1
    /tmp/lcms2_smoke || return 1
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
