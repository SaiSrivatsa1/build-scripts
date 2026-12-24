#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : patchelf
# Version       : 0.9
# Source repo   : https://github.com/NixOS/patchelf
# Tested on     : UBI:9.8
# Language      : C/C++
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
#   - C++ utility built with autoconf
#   - custom_install() publishes the artifact and wraps it in a shim wheel
#   - patchelf has no pyproject.toml or setup.py, so the default build fails
#   - License is GPL-3.0-or-later
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="patchelf"
PACKAGE_VERSION="${1:-0.9}"
PACKAGE_URL="https://github.com/NixOS/patchelf"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="patchelf"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
ARTIFACT_VERSION="${ARTIFACT_VERSION//_/.}"
LICENSE_SPDX="GPL-3.0-or-later"

# REQUIRED: Dependencies
RH_DEP_PKGS="automake"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # Configure, build and install into the artifact prefix
    ./bootstrap.sh || return 1
    ./configure --prefix="${prefix}" || return 1
    make -j"$(nproc)" || return 1
    make install || return 1

    # Publish the artifact for consumers
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim so the wheel ships the
    # binaries and data alongside the Python package marker
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/patchelf"

    # Copy the entire installed tree into the package subdirectory
    cp -r "${prefix}/." "${staging}/patchelf/"
    rm -f "${staging}/patchelf/env.sh" "${staging}/patchelf/manifest.json"
    touch "${staging}/patchelf/__init__.py"

    # Place the licence inside the package so it ships in the wheel
    _copy_license "${staging}/patchelf"
    _copy_license "${staging}"

    # Install static packaging files from SCRIPT_DIR (read-only bind-mount)
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${staging}/MANIFEST.in"

    # Build the wheel into dist/ where the template will find it
    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}"
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    make check
}

# pip's progress bar emits UTF-8 box-drawing bytes (0x81) that the host-side log reader cannot decode
export PIP_PROGRESS_BAR=off

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
