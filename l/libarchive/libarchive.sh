#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libarchive
# Version       : 3.7.7
# Source repo   : https://github.com/libarchive/libarchive
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="libarchive"
LIBARCHIVE_REQUESTED_VERSION="${1:-3.7.7}"
PACKAGE_VERSION="${LIBARCHIVE_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/libarchive/libarchive.git"
CLONE_DIR="libarchive"

PROVIDES_ARTIFACT="libarchive"
ARTIFACT_VERSION="${LIBARCHIVE_REQUESTED_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make cmake ninja-build pkgconfig python3-devel python3-pip zlib-devel bzip2-devel xz-devel zstd-devel lz4-devel openssl-devel libxml2-devel"
DEB_DEP_PKGS="git gcc g++ make cmake ninja-build pkg-config python3-dev python3-pip python3-venv zlib1g-dev libbz2-dev liblzma-dev libzstd-dev liblz4-dev libssl-dev libxml2-dev"
SLES_DEP_PKGS="git gcc gcc-c++ make cmake ninja pkg-config python3-devel python3-pip zlib-devel libbz2-devel xz-devel zstd-devel liblz4-devel libopenssl-devel libxml2-devel"

LICENSE_SPDX="BSD-2-Clause"
BUILD_SYSTEM="cmake"
CMAKE_OPTS="-DENABLE_TEST=ON -DENABLE_ACL=OFF -DENABLE_XATTR=OFF -DENABLE_ICONV=ON"

pre_clone() {
    PACKAGE_VERSION="v${LIBARCHIVE_REQUESTED_VERSION#v}"
    export PACKAGE_VERSION
}

pre_build() {
    # Each matrix case needs its own native build tree and upstream tests.
    local minor
    minor="$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" || return 1
    ARTIFACT_WORKSPACE="${ARTIFACT_WORKSPACE}/${PACKAGE_NAME}-python${minor}"
    export ARTIFACT_WORKSPACE
}

custom_test_command() {
    local artifact_dir lib_dir
    artifact_dir="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    # shellcheck source=/dev/null
    source "${artifact_dir}/env.sh"

    local test_status
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    git rev-parse HEAD > "${OUTPUT_DIR}/native-tests/source-commit.txt" || return 1
    ctest --test-dir "${SOURCE_DIR}/build" --output-on-failure --no-tests=error --parallel 2 \
        2>&1 | tee "${OUTPUT_DIR}/native-tests/ctest.log"
    test_status=("${PIPESTATUS[@]}")
    [[ ${test_status[0]} -eq 0 && ${test_status[1]} -eq 0 ]] || return 1

    lib_dir="${artifact_dir}/lib"
    if [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]]; then
        lib_dir="${artifact_dir}/lib64"
    fi
    ${CC:-gcc} "${SCRIPT_DIR}/libarchive_smoke.c" \
        -I"${artifact_dir}/include" -L"${lib_dir}" -Wl,-rpath,"${lib_dir}" \
        -larchive -o /tmp/libarchive_smoke || return 1
    /tmp/libarchive_smoke || return 1
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
