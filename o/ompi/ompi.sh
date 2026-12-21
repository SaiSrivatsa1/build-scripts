#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : ompi
# Version       : v4.0.2
# Source repo   : https://github.com/open-mpi/ompi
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
#   - Open MPI is a C library built with autoconf (autogen.pl + configure)
#   - custom_install() publishes the artifact and wraps it in a shim wheel
#   - ompi has no setup.py or pyproject.toml, so the default build fails
#   - C++ library built with autoconf
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="ompi"
PACKAGE_VERSION="${1:-v4.0.2}"
PACKAGE_URL="https://github.com/open-mpi/ompi"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="ompi"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
LICENSE_SPDX="BSD-3-Clause"

# REQUIRED: Dependencies
RH_DEP_PKGS="libtool"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # Generate configure, then build out of tree and install into the prefix
    ./autogen.pl || return 1
    mkdir -p build
    (cd build && ../configure --prefix="${prefix}" && make -j"$(nproc)" && make install) || return 1

    # Publish the artifact for consumers
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim wheel
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/ompi"
    cp -r "${prefix}/." "${staging}/ompi/" || return 1
    rm -f "${staging}/ompi/env.sh" "${staging}/ompi/manifest.json"
    touch "${staging}/ompi/__init__.py"
    _copy_license "${staging}/ompi"

    # Static packaging files are read from SCRIPT_DIR (read-only bind-mount)
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${staging}/MANIFEST.in"

    # Build the wheel into dist/ where the template will find it
    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}" || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    make -C build check
}

# pip's progress bar emits UTF-8 box characters (byte 0x81) that the log streamer cannot decode as charmap
export PIP_PROGRESS_BAR=off

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
