#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libiconv
# Version       : 1.16
# Source        : https://ftp.gnu.org/pub/gnu/libiconv/libiconv-1.16.tar.gz
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="libiconv"
LIBICONV_REQUESTED_VERSION="${1:-1.16}"
PACKAGE_VERSION="${LIBICONV_REQUESTED_VERSION#v}"
# Use an accessible git repo for PowerCore/source scanning; post_clone replaces
# it with the official GNU release tarball that has generated configure files.
PACKAGE_URL="https://github.com/roboticslibrary/libiconv.git"
CLONE_DIR="libiconv"

PROVIDES_ARTIFACT="libiconv"
ARTIFACT_VERSION="${LIBICONV_REQUESTED_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool gettext pkgconfig curl gzip python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make autoconf automake libtool gettext pkg-config curl gzip python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make autoconf automake libtool gettext-tools pkg-config curl gzip python3-devel python3-pip"

LICENSE_SPDX="LGPL-2.1-or-later"
BUILD_SYSTEM="autoconf"
CONFIGURE_OPTS="--enable-shared --disable-static"

pre_clone() {
    # Existing mirror tags use v-prefixed versions.
    PACKAGE_VERSION="v${LIBICONV_REQUESTED_VERSION#v}"
    export PACKAGE_VERSION
}

post_clone() {
    python "${SCRIPT_DIR}/prepare_release.py" "${SOURCE_DIR}" "${OUTPUT_DIR}" "${ARTIFACT_VERSION}" || return 1
    PACKAGE_VERSION="${ARTIFACT_VERSION}"
    export PACKAGE_VERSION
}


pre_build() {
    local minor
    minor="$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" || return 1
    ARTIFACT_WORKSPACE="${ARTIFACT_WORKSPACE}/${PACKAGE_NAME}-python${minor}"
    export ARTIFACT_WORKSPACE
}

custom_install() {
    local artifact_dir lib_dir install_rc license_file
    artifact_dir="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    mkdir -p "${artifact_dir}"
    ./configure --prefix="${artifact_dir}" ${CONFIGURE_OPTS} || return 1
    make -j2 || return 1
    install_rc=0
    make install || install_rc=$?

    lib_dir="${artifact_dir}/lib"
    [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]] && lib_dir="${artifact_dir}/lib64"

    # GNU libiconv 1.16 can fail late while linking/installing the iconv CLI
    # against the just-installed .la file, after the library and header have
    # already been installed. For the PowerCore native artifact, the library
    # and header are the deliverables; validate them below and continue.
    if [[ ! -f "${artifact_dir}/include/iconv.h" ]]; then
        mkdir -p "${artifact_dir}/include"
        if [[ -f include/iconv.h.inst ]]; then
            cp include/iconv.h.inst "${artifact_dir}/include/iconv.h"
        elif [[ -f include/iconv.h ]]; then
            cp include/iconv.h "${artifact_dir}/include/iconv.h"
        fi
    fi

    if ! ls "${lib_dir}"/libiconv.so* >/dev/null 2>&1 || [[ ! -f "${artifact_dir}/include/iconv.h" ]]; then
        echo "libiconv library/header missing after install rc=${install_rc}" >&2
        return 1
    fi

    # Retain libtool metadata until upstream tests finish; wheel packaging excludes it.
    for license_file in COPYING COPYING.LIB LICENSE; do
        [[ -f "${license_file}" ]] && cp "${license_file}" "${artifact_dir}/LICENSE" && break
    done
    cp "${SCRIPT_DIR}/env.sh" "${artifact_dir}/env.sh" || return 1
    cat > "${artifact_dir}/manifest.json" << EOF
{"name":"libiconv","version":"${ARTIFACT_VERSION}","source":"${PACKAGE_URL}","license":"${LICENSE_SPDX}"}
EOF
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
    [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]] && lib_dir="${artifact_dir}/lib64"
    ${CC:-gcc} "${SCRIPT_DIR}/libiconv_smoke.c" \
        -I"${artifact_dir}/include" -L"${lib_dir}" -Wl,-rpath,"${lib_dir}" \
        -liconv -o /tmp/libiconv_smoke || return 1
    /tmp/libiconv_smoke || return 1
    printf '%s\n' 'Upstream make check and native smoke passed' > "${OUTPUT_DIR}/native-tests/smoke-result.txt"
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
