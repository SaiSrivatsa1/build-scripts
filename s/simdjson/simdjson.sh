#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : simdjson
# Version       : v3.10.1
# Source repo   : https://github.com/simdjson/simdjson
# Tested on     : UBI:9.8
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Sai-Sindhuri-Avulamanda <Sai.Sindhuri.Avulamanda@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - Installed prefix is published as an artifact and wrapped whole into one wheel
#   - Tests are upstream's ctest suite (SIMDJSON_DEVELOPER_MODE); test data is fetched at configure time
#   - C++ library built with cmake
#   - Compiled extension makes the wheel architecture-specific
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="simdjson"
PACKAGE_VERSION="${1:-v3.10.1}"
PACKAGE_URL="https://github.com/simdjson/simdjson"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="simdjson"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
LICENSE_SPDX="Apache-2.0"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix dest staging
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    dest="${PWD}/_install_root"
    staging="${PWD}/_wheel_staging"

    cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
        -DSIMDJSON_DEVELOPER_MODE=ON \
        -DCMAKE_INSTALL_PREFIX="${prefix}" || return 1
    cmake --build build -j4 || return 1

    rm -rf "${dest}"
    DESTDIR="${dest}" cmake --install build || return 1
    [ -d "${dest}${prefix}" ] || return 1
    mkdir -p "${prefix}"
    cp -a "${dest}${prefix}/." "${prefix}/" || return 1

    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    rm -rf "${staging}"
    mkdir -p "${staging}/simdjson" || return 1
    cp -r "${dest}${prefix}/." "${staging}/simdjson/" || return 1
    rm -f "${staging}/simdjson/env.sh" "${staging}/simdjson/manifest.json"
    touch "${staging}/simdjson/__init__.py"
    _copy_license "${staging}"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"

    python -m build --wheel --no-isolation --outdir "${PWD}/dist" "${staging}" || return 1
    ls "${PWD}"/dist/*.whl > /dev/null || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    ctest --test-dir "${PWD}/build" -j4 --output-on-failure
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
