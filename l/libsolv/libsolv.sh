#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libsolv
# Version       : 0.7.24
# Source repo   : https://github.com/openSUSE/libsolv
# Tested on     : UBI:9.6
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="libsolv"
PACKAGE_VERSION="${1:-0.7.24}"
PACKAGE_URL="https://github.com/openSUSE/libsolv.git"
CLONE_DIR="libsolv"
PROVIDES_ARTIFACT="libsolv"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
RH_DEP_PKGS="git gcc gcc-c++ make cmake ninja-build pkgconfig bzip2-devel xz-devel zlib-devel expat-devel python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make cmake ninja-build pkg-config libbz2-dev liblzma-dev zlib1g-dev libexpat1-dev python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make cmake ninja pkg-config libbz2-devel xz-devel zlib-devel libexpat-devel python3-devel python3-pip"
LICENSE_SPDX="BSD-3-Clause"
BUILD_SYSTEM="cmake"
CMAKE_OPTS="-G Ninja -DENABLE_PYTHON=OFF -DENABLE_PERL=OFF -DENABLE_RUBY=OFF -DENABLE_COMPLEX_DEPS=ON -DMULTI_SEMANTICS=ON -DDEBIAN=ON"
pre_build() {
    # Each matrix case needs its own native build tree and upstream tests.
    local minor
    minor="$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" || return 1
    ARTIFACT_WORKSPACE="${ARTIFACT_WORKSPACE}/${PACKAGE_NAME}-python${minor}"
    export ARTIFACT_WORKSPACE
}

custom_test_command(){
    local a l
    a="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    source "${a}/env.sh"
    local test_status
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    git rev-parse HEAD > "${OUTPUT_DIR}/native-tests/source-commit.txt" || return 1
    ctest --test-dir "${SOURCE_DIR}/build" --output-on-failure --no-tests=error --parallel 2 \
        2>&1 | tee "${OUTPUT_DIR}/native-tests/ctest.log"
    test_status=("${PIPESTATUS[@]}")
    [[ ${test_status[0]} -eq 0 && ${test_status[1]} -eq 0 ]] || return 1
    l="${a}/lib"; [[ ! -d "$l" && -d "${a}/lib64" ]] && l="${a}/lib64"
    ${CC:-gcc} "${SCRIPT_DIR}/libsolv_smoke.c" -I"${a}/include" -L"$l" -Wl,-rpath,"$l" -lsolv -o /tmp/libsolv_smoke || return 1
    /tmp/libsolv_smoke || return 1
}
# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
