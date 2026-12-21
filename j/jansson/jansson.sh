#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : jansson
# Version       : 2.14
# Source repo   : https://github.com/akheron/jansson
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="jansson"
JANSSON_REQUESTED_VERSION="${1:-2.14}"
PACKAGE_VERSION="${JANSSON_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/akheron/jansson.git"
CLONE_DIR="jansson"

PROVIDES_ARTIFACT="jansson"

RH_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkgconfig python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make autoconf automake libtool pkg-config python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkg-config python3-devel python3-pip"

LICENSE_SPDX="MIT"
BUILD_SYSTEM="autoconf"
CONFIGURE_OPTS="--disable-static"

pre_clone() {
    PACKAGE_VERSION="v${JANSSON_REQUESTED_VERSION#v}"
    export PACKAGE_VERSION
}

post_clone() {
    python "${SCRIPT_DIR}/prepare_tests.py" "${SOURCE_DIR}" "${OUTPUT_DIR}" || return 1
}

pre_build() {
    export CC=gcc CXX=g++
    local minor
    minor="$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" || return 1
    ARTIFACT_WORKSPACE="${ARTIFACT_WORKSPACE}/${PACKAGE_NAME}-python${minor}"
    export ARTIFACT_WORKSPACE
}

custom_test_command() {
    # Run the complete upstream gate, including export checks. Preserve failures
    # rather than silently replacing make check with a subset of API tests.
    local statuses
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    git rev-parse HEAD > "${OUTPUT_DIR}/native-tests/source-commit.txt" || return 1
    make -j1 check 2>&1 | tee "${OUTPUT_DIR}/native-tests/make-check.log"
    statuses=("${PIPESTATUS[@]}")
    # Automake's console summary omits the individual failing suite details.
    local log
    while IFS= read -r -d '' log; do
        mkdir -p "${OUTPUT_DIR}/native-tests/details/$(dirname "${log}")" || return 1
        cp "${log}" "${OUTPUT_DIR}/native-tests/details/${log}" || return 1
    done < <(find . -type f \( -name '*.log' -o -name '*.trs' \) -print0)
    if command -v clang-format >/dev/null 2>&1; then
        clang-format --version > "${OUTPUT_DIR}/native-tests/clang-format-version.txt" || return 1
    fi
    [[ ${statuses[0]} -eq 0 && ${statuses[1]} -eq 0 ]] || return 1
    printf '%s\n' 'Full upstream make check passed' > "${OUTPUT_DIR}/native-tests/smoke-result.txt"
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
