#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libcurl
# Version       : 8.12.1
# Source repo   : https://github.com/curl/curl
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="libcurl"
LIBCURL_REQUESTED_VERSION="${1:-8.12.1}"
PACKAGE_VERSION="${LIBCURL_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/curl/curl.git"
CLONE_DIR="curl"

PROVIDES_ARTIFACT="libcurl"
ARTIFACT_VERSION="${LIBCURL_REQUESTED_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make cmake ninja-build pkgconfig python3-devel python3-pip openssl-devel zlib-devel"
DEB_DEP_PKGS="git gcc g++ make cmake ninja-build pkg-config python3-dev python3-pip python3-venv libssl-dev zlib1g-dev libbrotli-dev libpsl-dev libidn2-dev"
SLES_DEP_PKGS="git gcc gcc-c++ make cmake ninja pkg-config python3-devel python3-pip libopenssl-devel zlib-devel libbrotli-devel libpsl-devel libidn2-devel"

LICENSE_SPDX="curl"
BUILD_SYSTEM="cmake"
CMAKE_OPTS="-DBUILD_SHARED_LIBS=ON -DBUILD_STATIC_LIBS=OFF -DBUILD_CURL_EXE=ON -DBUILD_EXAMPLES=OFF -DBUILD_TESTING=ON -DCURL_USE_OPENSSL=ON -DCURL_USE_LIBPSL=OFF -DUSE_LIBIDN2=OFF -DCURL_BROTLI=OFF -DCURL_ZSTD=OFF"

pre_clone() {
    PACKAGE_VERSION="curl-${LIBCURL_REQUESTED_VERSION//./_}"
    export PACKAGE_VERSION
}

post_clone() {
    python "${SCRIPT_DIR}/prepare_release.py" "${SOURCE_DIR}" "${OUTPUT_DIR}" "${ARTIFACT_VERSION}" || return 1
}

pre_build() {
    # Each matrix case needs its own native build tree and upstream tests.
    local minor
    minor="$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" || return 1
    ARTIFACT_WORKSPACE="${ARTIFACT_WORKSPACE}/${PACKAGE_NAME}-python${minor}"
    export ARTIFACT_WORKSPACE
}

custom_test_command() {
    local artifact_dir lib_dir curl_bin
    artifact_dir="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    # shellcheck source=/dev/null
    source "${artifact_dir}/env.sh"
    local test_status
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    git rev-parse HEAD > "${OUTPUT_DIR}/native-tests/source-commit.txt" || return 1
    # curl uses custom runtests.pl targets, not CTest registration.
    cmake --build "${SOURCE_DIR}/build" --target test-full --parallel 2 \
        2>&1 | tee "${OUTPUT_DIR}/native-tests/upstream-tests.log"
    test_status=("${PIPESTATUS[@]}")
    [[ ${test_status[0]} -eq 0 && ${test_status[1]} -eq 0 ]] || return 1
    curl_bin="${artifact_dir}/bin/curl"
    [[ -x "${curl_bin}" ]] && "${curl_bin}" --version | head -2
    lib_dir="${artifact_dir}/lib"
    if [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]]; then
        lib_dir="${artifact_dir}/lib64"
    fi
    ${CC:-gcc} "${SCRIPT_DIR}/libcurl_smoke.c" \
        -I"${artifact_dir}/include" -L"${lib_dir}" -Wl,-rpath,"${lib_dir}" \
        -lcurl -o /tmp/libcurl_smoke || return 1
    /tmp/libcurl_smoke || return 1
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
