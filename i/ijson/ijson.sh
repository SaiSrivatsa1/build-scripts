#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : ijson
# Version       : 3.3.0
# Source repo   : https://github.com/ICRAR/ijson
# Tested on     : UBI:9.6
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="ijson"
IJSON_REQUESTED_VERSION="${1:-3.3.0}"
PACKAGE_VERSION="${IJSON_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/ICRAR/ijson.git"
CLONE_DIR="ijson"

RH_DEP_PKGS="git gcc make python3-devel python3-pip yajl-devel"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv libyajl-dev"
SLES_DEP_PKGS="git python3-devel python3-pip libyajl-devel"

LICENSE_SPDX="BSD-3-Clause"

pre_clone() {
    PACKAGE_VERSION="v${IJSON_REQUESTED_VERSION#v}"
    export PACKAGE_VERSION
}

pre_build() {
    # Use upstream's explicit embedded-YAJL build, never its pure-Python fallback.
    git submodule update --init --recursive cextern/yajl || return 1
    mkdir -p "${OUTPUT_DIR}/native-dependencies" || return 1
    git -C cextern/yajl rev-parse HEAD > "${OUTPUT_DIR}/native-dependencies/yajl-commit.txt" || return 1
    [[ "$(git -C cextern/yajl rev-parse HEAD)" == a0ecdde0c042b9256170f2f8890dd9451a4240aa ]] || return 1
    cp cextern/yajl/COPYING LICENSE.yajl || return 1
    [[ ! -e setup.cfg ]] || { log_error "Unexpected upstream setup.cfg; review before overlay"; return 1; }
    cp "${SCRIPT_DIR}/setup.cfg" setup.cfg || return 1
    export IJSON_EMBED_YAJL=1 IJSON_BUILD_YAJL2C=1
}

custom_install() {
    # Build directly from the pinned checkout. The upstream sdist omits YAJL's
    # submodule, so building a wheel via that sdist loses required native sources.
    python -m build --wheel --no-isolation || return 1
}

pre_test() {
    python -m pip install cffi
}

custom_test_command() {
    local repo_dir="$(pwd)"
    (cd /tmp && python -I "${SCRIPT_DIR}/installed_tests.py" ijson \
        "${IJSON_REQUESTED_VERSION#v}" "${repo_dir}" "${OUTPUT_DIR}")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
