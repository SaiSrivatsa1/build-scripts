#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pcre
# Version       : master
# Source repo   : https://github.com/luvit/pcre
# Tested on     : UBI:9.8
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Keerthana G R <Keerthana.G.R@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - Builds the native PCRE 8.45 C/C++ libraries with CMake (8/16/32-bit, UTF and Unicode properties, shared)
#   - Publishes the install prefix as the "pcre" artifact and wraps it, whole, in a platform wheel
#   - No Python extension is built: the checkout ships no Python packaging, so there are no Python dependencies
#   - Tests run through upstream's CMake test suite (ctest) from the build tree, as the reference run did
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="pcre"
PACKAGE_VERSION="${1:-master}"
PACKAGE_URL="https://github.com/luvit/pcre"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="pcre"
# PACKAGE_VERSION is the branch "master"; the release it holds is 8.45 (configure.ac pcre_major/pcre_minor)
ARTIFACT_VERSION="8.45"
# COPYING in this checkout is a stub that points at LICENCE
LICENSE_FILE="LICENCE"
LICENSE_SPDX="BSD-3-Clause"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    rm -rf build
    mkdir build
    (
        cd build || exit 1
        cmake .. \
            -DCMAKE_INSTALL_PREFIX="${prefix}" \
            '-DCMAKE_INSTALL_RPATH=$ORIGIN:$ORIGIN/../lib64' \
            -DBUILD_SHARED_LIBS=ON \
            -DPCRE_BUILD_PCRE16=ON \
            -DPCRE_BUILD_PCRE32=ON \
            -DPCRE_SUPPORT_UNICODE_PROPERTIES=ON \
            -DPCRE_BUILD_TESTS=ON || exit 1
        make -j"$(nproc)" || exit 1
        make install || exit 1
    ) || return 1
    [[ -f "${prefix}/include/pcre.h" ]] || { echo "pcre.h missing from ${prefix}"; return 1; }

    # Publish the artifact for consumers
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim wheel
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/pcre"
    cp -r "${prefix}/." "${staging}/pcre/"
    rm -f "${staging}/pcre/env.sh" "${staging}/pcre/manifest.json"
    touch "${staging}/pcre/__init__.py"
    _copy_license "${staging}/pcre"
    # Static packaging files are read from the read-only SCRIPT_DIR
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"

    # Build the wheel into dist/ where the template will find it
    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}" || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    [[ -d build ]] || { echo "build/ missing: custom_install did not run"; return 1; }
    ctest --test-dir build --output-on-failure
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
