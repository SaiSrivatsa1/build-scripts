#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : abseil-cpp
# Version       : 20240116.2
# Source repo   : https://github.com/abseil/abseil-cpp.git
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
#   - Tests are upstream's ctest suite; GoogleTest is fetched at configure time
#   - C++ library built with cmake
#   - Compiled extension makes the wheel architecture-specific
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="abseil-cpp"
PACKAGE_VERSION="${1:-20240116.2}"
PACKAGE_URL="https://github.com/abseil/abseil-cpp.git"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="abseil-cpp"
ARTIFACT_VERSION="${PACKAGE_VERSION}"
LICENSE_SPDX="Apache-2.0"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix dest staging
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    dest="${PWD}/_install_root"
    staging="${PWD}/_wheel_staging"

    cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
        -DABSL_BUILD_TESTING=ON -DABSL_USE_GOOGLETEST_HEAD=ON \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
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
    mkdir -p "${staging}/abseil_cpp" || return 1
    cp -r "${dest}${prefix}/." "${staging}/abseil_cpp/" || return 1
    rm -f "${staging}/abseil_cpp/env.sh" "${staging}/abseil_cpp/manifest.json"
    touch "${staging}/abseil_cpp/__init__.py"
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
