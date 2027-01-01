#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libevent
# Version       : release-2.1.12-stable
# Source repo   : https://github.com/libevent/libevent
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="libevent"
PACKAGE_VERSION="${1:-release-2.1.12-stable}"
PACKAGE_URL="https://github.com/libevent/libevent.git"
CLONE_DIR="libevent"

PROVIDES_ARTIFACT="libevent"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make cmake ninja-build pkgconfig python3-devel python3-pip openssl-devel zlib-devel"
DEB_DEP_PKGS="git gcc g++ make cmake ninja-build pkg-config python3-dev python3-pip python3-venv libssl-dev zlib1g-dev"
SLES_DEP_PKGS="git gcc gcc-c++ make cmake ninja pkg-config python3-devel python3-pip libopenssl-devel zlib-devel"

LICENSE_SPDX="BSD-3-Clause"
BUILD_SYSTEM="cmake"
CMAKE_OPTS="-DEVENT__DISABLE_SAMPLES=ON -DEVENT__DISABLE_REGRESS=OFF -DEVENT__DISABLE_TESTS=OFF -DEVENT__LIBRARY_TYPE=SHARED"

post_clone() {
    python "${SCRIPT_DIR}/prepare_tests.py" "${SOURCE_DIR}" || return 1
    python "${SCRIPT_DIR}/prepare_openssl.py" "${SOURCE_DIR}" "${OUTPUT_DIR}" || return 1
    python "${SCRIPT_DIR}/prepare_http_tls.py" "${SOURCE_DIR}" "${OUTPUT_DIR}" || return 1
    python "${SCRIPT_DIR}/prepare_monotonic.py" "${SOURCE_DIR}" "${OUTPUT_DIR}" || return 1
    python "${SCRIPT_DIR}/prepare_http_bad_request.py" "${SOURCE_DIR}" "${OUTPUT_DIR}" || return 1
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
    # Avoid concurrent regression processes starving the unchanged microsecond
    # monotonic-clock assertions on the constrained two-CPU builder.
    ctest --test-dir "${SOURCE_DIR}/build" --output-on-failure --no-tests=error --parallel 1 \
        2>&1 | tee "${OUTPUT_DIR}/native-tests/ctest.log"
    test_status=("${PIPESTATUS[@]}")
    [[ ${test_status[0]} -eq 0 && ${test_status[1]} -eq 0 ]] || return 1
    lib_dir="${artifact_dir}/lib"
    if [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]]; then
        lib_dir="${artifact_dir}/lib64"
    fi
    ${CC:-gcc} "${SCRIPT_DIR}/libevent_smoke.c" \
        -I"${artifact_dir}/include" -L"${lib_dir}" -Wl,-rpath,"${lib_dir}" \
        -levent -o /tmp/libevent_smoke || return 1
    /tmp/libevent_smoke || return 1
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
