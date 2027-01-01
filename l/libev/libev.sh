#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libev
# Version       : 4.33
# Source        : https://deb.debian.org/debian/pool/main/libe/libev/libev_4.33.orig.tar.gz
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="libev"
LIBEV_REQUESTED_VERSION="${1:-4.33}"
PACKAGE_VERSION="${LIBEV_REQUESTED_VERSION#v}"
# Hash-pinned upstream release archive hosted by Debian; no Git bootstrap.
PACKAGE_URL="https://deb.debian.org/debian/pool/main/libe/libev/libev_4.33.orig.tar.gz"
CLONE_DIR="libev"

PROVIDES_ARTIFACT="libev"
ARTIFACT_VERSION="${LIBEV_REQUESTED_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkgconfig curl gzip python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make autoconf automake libtool pkg-config curl gzip python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkg-config curl gzip python3-devel python3-pip"

LICENSE_SPDX="BSD-2-Clause OR GPL-2.0-or-later"
BUILD_SYSTEM="autoconf"
CONFIGURE_OPTS="--enable-shared --disable-static"
# Avoid intermittent/racy manpage install failure in install-man3; headers/libs
# are sufficient for the native artifact and smoke test.
INSTALL_TARGET="install-exec"

pre_clone() {
    [[ "${ARTIFACT_VERSION}" == "4.33" ]] || return 1
    # The base template loads its clone function before this hook. Override it
    # package-locally to acquire the archive directly; shared v2-templates stay intact.
    clone_repository() {
        local release_dir
        release_dir="$(mktemp -d "${TMPDIR:-/tmp}/libev-4.33.XXXXXX")" || report_clone_fail
        python "${SCRIPT_DIR}/prepare_release.py" "${release_dir}" "${OUTPUT_DIR}" "${ARTIFACT_VERSION}" || report_clone_fail
        cd "${release_dir}" || report_clone_fail
    }
}

pre_build() {
    local minor
    minor="$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" || return 1
    ARTIFACT_WORKSPACE="${ARTIFACT_WORKSPACE}/${PACKAGE_NAME}-python${minor}"
    export ARTIFACT_WORKSPACE
}

post_build() {
    local artifact_dir
    artifact_dir="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    mkdir -p "${artifact_dir}/include"
    for header in ev.h ev++.h event.h; do
        [[ -f "${header}" ]] && cp "${header}" "${artifact_dir}/include/${header}"
    done
    _build_native_payload_wheel || report_wheel_fail
}

custom_test_command() {
    local artifact_dir lib_dir
    artifact_dir="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    # shellcheck source=/dev/null
    source "${artifact_dir}/env.sh"
    local statuses
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    # release-source.json records the archive and extracted-file hashes; no Git source.
    make check 2>&1 | tee "${OUTPUT_DIR}/native-tests/make-check.log"
    statuses=("${PIPESTATUS[@]}")
    [[ ${statuses[0]} -eq 0 && ${statuses[1]} -eq 0 ]] || return 1
    lib_dir="${artifact_dir}/lib"
    [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]] && lib_dir="${artifact_dir}/lib64"
    ${CC:-gcc} "${SCRIPT_DIR}/libev_smoke.c" \
        -I"${artifact_dir}/include" -L"${lib_dir}" -Wl,-rpath,"${lib_dir}" \
        -lev -lm -o /tmp/libev_smoke || return 1
    /tmp/libev_smoke 2>&1 | tee "${OUTPUT_DIR}/native-tests/api-smoke.log"
    statuses=("${PIPESTATUS[@]}")
    [[ ${statuses[0]} -eq 0 && ${statuses[1]} -eq 0 ]] || return 1
    # The pinned 4.33 archive ships no tests or TESTS entry; make check is a
    # no-op and is not counted as an upstream suite. The API smoke is real.
    printf '%s\n' 'Native API smoke passed; release archive ships no upstream tests' > "${OUTPUT_DIR}/native-tests/smoke-result.txt"
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
