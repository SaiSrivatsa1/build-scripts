#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libpq
# Version       : 17.4
# Source repo   : https://github.com/postgres/postgres
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="libpq"
LIBPQ_REQUESTED_VERSION="${1:-17.4}"
PACKAGE_VERSION="${LIBPQ_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/postgres/postgres.git"
CLONE_DIR="postgres"

PROVIDES_ARTIFACT="libpq"
ARTIFACT_VERSION="${LIBPQ_REQUESTED_VERSION#v}"

RH_DEP_PKGS="git gcc gcc-c++ make flex bison perl pkgconfig python3-devel python3-pip openssl-devel zlib-devel readline-devel"
DEB_DEP_PKGS="git gcc g++ make flex bison perl pkg-config python3-dev python3-pip python3-venv libssl-dev zlib1g-dev libreadline-dev"
SLES_DEP_PKGS="git gcc gcc-c++ make flex bison perl pkg-config python3-devel python3-pip libopenssl-devel zlib-devel readline-devel"

LICENSE_SPDX="PostgreSQL"
BUILD_SYSTEM="autoconf"
CONFIGURE_OPTS="--with-openssl --with-zlib --without-icu --without-ldap --without-pam --without-systemd --without-tcl --without-perl --without-python"

pre_clone() {
    PACKAGE_VERSION="REL_${LIBPQ_REQUESTED_VERSION//./_}"
    export PACKAGE_VERSION
}

pre_build() {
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

    local statuses
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    git rev-parse HEAD > "${OUTPUT_DIR}/native-tests/source-commit.txt" || return 1
    # The root PostgreSQL regression target starts a private test server;
    # the libpq subdirectory alone does not exercise client/server behavior.
    make -j2 check 2>&1 | tee "${OUTPUT_DIR}/native-tests/make-check.log"
    statuses=("${PIPESTATUS[@]}")
    if [[ -f src/test/regress/regression.diffs ]]; then
        cp src/test/regress/regression.diffs "${OUTPUT_DIR}/native-tests/regression.diffs" || return 1
    fi
    [[ ${statuses[0]} -eq 0 && ${statuses[1]} -eq 0 ]] || return 1

    lib_dir="${artifact_dir}/lib"
    if [[ ! -d "${lib_dir}" && -d "${artifact_dir}/lib64" ]]; then
        lib_dir="${artifact_dir}/lib64"
    fi
    ${CC:-gcc} "${SCRIPT_DIR}/libpq_smoke.c" \
        -I"${artifact_dir}/include" -I"${artifact_dir}/include/postgresql" \
        -L"${lib_dir}" -Wl,-rpath,"${lib_dir}" -lpq -o /tmp/libpq_smoke || return 1
    /tmp/libpq_smoke || return 1
    printf '%s\n' 'Full upstream make check and native smoke passed' > "${OUTPUT_DIR}/native-tests/smoke-result.txt"
}

# Package the native installation using this directory's static wheel project.
source "${SCRIPT_DIR}/build_native_wheel.sh"
post_build() {
    _build_native_payload_wheel || report_wheel_fail
}
source "${SCRIPT_DIR}/../../v2-templates/base.sh"
