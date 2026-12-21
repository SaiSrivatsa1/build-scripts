#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pixman
# Version       : pixman-0.40.0
# Source repo   : https://gitlab.freedesktop.org/pixman/pixman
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
#     setuptools shim, and publishes the artifact for consumers via BUILD_DEPS
#
# Notes:
#   - C library built with autoconf; no Python component upstream
#   - custom_install() builds the library, wraps the installed prefix in a
#   - License is COPYING; LICENSE_FILE tells _copy_license where to find it
#   - C library built with autoconf
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="pixman"
PACKAGE_VERSION="${1:-pixman-0.40.0}"
PACKAGE_URL="https://gitlab.freedesktop.org/pixman/pixman"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="pixman"
ARTIFACT_VERSION="${PACKAGE_VERSION#pixman-}"
# upstream licence is COPYING; the helper searches by this name
LICENSE_FILE="COPYING"
LICENSE_SPDX="MIT"

# REQUIRED: Dependencies
RH_DEP_PKGS="automake libtool"

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # Build and install the native library into the artifact prefix
    ./autogen.sh
    ./configure --prefix="${prefix}"
    make -j"$(nproc)"
    make install

    # Publish the artifact
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim so the wheel ships
    # the shared objects and headers alongside the Python package marker
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/pixman"

    # Copy installed tree into the package subdirectory
    cp -r "${prefix}/lib"     "${staging}/pixman/lib"
    cp -r "${prefix}/include" "${staging}/pixman/include"
    touch "${staging}/pixman/__init__.py"

    # Place the licence inside the package so it ships in the wheel
    _copy_license "${staging}/pixman"

    # Install static packaging files from SCRIPT_DIR (read-only bind-mount)
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${staging}/MANIFEST.in"

    # Build the wheel; python -m build honours --no-isolation
    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}"
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    make check
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
