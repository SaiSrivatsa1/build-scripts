#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : lame
# Version       : 3.100
# Source repo   : https://github.com/rbrito/lame
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="lame"
LAME_REQUESTED_VERSION="${1:-3.100}"
PACKAGE_VERSION="${LAME_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/rbrito/lame.git"
CLONE_DIR="lame"

PROVIDES_ARTIFACT="lame"
ARTIFACT_VERSION="${LAME_REQUESTED_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkgconfig python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make autoconf automake libtool pkg-config python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool pkg-config python3-devel python3-pip"

LICENSE_SPDX="LGPL-2.0-or-later"
BUILD_SYSTEM="autoconf"
CONFIGURE_OPTS="--enable-shared --disable-static --disable-nasm"
INSTALL_TARGET="install"

pre_clone() {
    case "${LAME_REQUESTED_VERSION#v}" in
        3.100) PACKAGE_VERSION="lame3_100_with_psymodel_v3_99_5" ;;
        *) PACKAGE_VERSION="${LAME_REQUESTED_VERSION}" ;;
    esac
    export PACKAGE_VERSION
}

post_clone() {
    python "${SCRIPT_DIR}/prepare_release.py" "${SOURCE_DIR}" "${OUTPUT_DIR}" "${ARTIFACT_VERSION}" || return 1
}

pre_build() {
    local minor
    minor="$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" || return 1
    ARTIFACT_WORKSPACE="${ARTIFACT_WORKSPACE}/${PACKAGE_NAME}-python${minor}"
    export ARTIFACT_WORKSPACE
}

custom_test_command() {
    local artifact_dir lib_dir tmpdir
    artifact_dir="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    # shellcheck source=/dev/null
    source "${artifact_dir}/env.sh"
    local statuses
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    git rev-parse HEAD > "${OUTPUT_DIR}/native-tests/source-commit.txt" || return 1
    make check 2>&1 | tee "${OUTPUT_DIR}/native-tests/make-check.log"
    statuses=("${PIPESTATUS[@]}")
    [[ ${statuses[0]} -eq 0 && ${statuses[1]} -eq 0 ]] || return 1

    local lame_bin="${artifact_dir}/bin/lame"
    [[ -x "${lame_bin}" ]] || { echo "lame executable not found at ${lame_bin}"; return 1; }
    "${lame_bin}" --version | head -3
    tmpdir="$(mktemp -d)"
    "${lame_bin}" --quiet "${SCRIPT_DIR}/tone.wav" "${tmpdir}/tone.mp3" || { rm -rf "${tmpdir}"; return 1; }
    [[ -s "${tmpdir}/tone.mp3" ]] || { rm -rf "${tmpdir}"; return 1; }
    "${lame_bin}" --quiet --decode "${tmpdir}/tone.mp3" "${tmpdir}/decoded.wav" || { rm -rf "${tmpdir}"; return 1; }
    [[ -s "${tmpdir}/decoded.wav" ]] || { rm -rf "${tmpdir}"; return 1; }
    cp "${tmpdir}/tone.mp3" "${tmpdir}/decoded.wav" "${OUTPUT_DIR}/native-tests/" || return 1
    rm -rf "${tmpdir}"
    echo "lame encode/decode smoke test passed" | tee "${OUTPUT_DIR}/native-tests/smoke-result.txt"
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
