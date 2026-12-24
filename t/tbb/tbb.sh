#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tbb
# Version       : v2021.8.0
# Source repo   : https://github.com/uxlfoundation/oneTBB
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
#   - C++ library built with cmake; installed prefix is published as an artifact
#   - Prefix is wrapped whole into one wheel named tbb (libraries only, as upstream's wheel)
#   - Tests are upstream's ctest suite (TBB_TEST defaults ON)
#   - C++ library built with cmake
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="tbb"
PACKAGE_VERSION="${1:-v2021.8.0}"
PACKAGE_URL="https://github.com/uxlfoundation/oneTBB"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="tbb"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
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

    # GCC 13 -Wuninitialized false positive in _segment_table.h:63 is fatal under TBB_STRICT (CMakeLists.txt:98)
    # test/common/utils_assert.h:37 calls abort() without <cstdlib>; fails on GCC 13 on any arch
    cmake -S . -B build -DCMAKE_BUILD_TYPE=Release -DTBB_STRICT=OFF \
        -DCMAKE_CXX_FLAGS="-include cstdlib" \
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
    mkdir -p "${staging}/tbb" || return 1
    cp -r "${dest}${prefix}/." "${staging}/tbb/" || return 1
    rm -f "${staging}/tbb/env.sh" "${staging}/tbb/manifest.json"
    touch "${staging}/tbb/__init__.py"
    _copy_license "${staging}"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"

    python -m build --wheel --no-isolation --outdir "${PWD}/dist" "${staging}" || return 1
    ls "${PWD}"/dist/*.whl > /dev/null || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    ctest --test-dir "${PWD}/build" -j4 --timeout 600 --output-on-failure
}

# auditwheel resolves libtbbmalloc.so.2 (needed by libtbbmalloc_proxy) only via LD_LIBRARY_PATH
export LD_LIBRARY_PATH="${ARTIFACT_WORKSPACE}/${PROVIDES_ARTIFACT}/${ARTIFACT_VERSION}/lib64:${LD_LIBRARY_PATH:-}"

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
