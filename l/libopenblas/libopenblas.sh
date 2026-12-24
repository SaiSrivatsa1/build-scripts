#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libopenblas
# Version       : v0.3.21
# Source repo   : https://github.com/OpenMathLib/OpenBLAS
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
#     the prefix in a setuptools shim wheel for consumers via BUILD_DEPS
#
# Notes:
#   - OpenBLAS native library built with make; TARGET=Z14 for s390x
#   - custom_install() builds, installs, publishes the artifact, then wraps
#   - Fortran compiler required; gcc-fortran provides gfortran on RHEL9
#   - License is LICENSE (BSD-3-Clause)
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="libopenblas"
PACKAGE_VERSION="${1:-v0.3.21}"
PACKAGE_URL="https://github.com/OpenMathLib/OpenBLAS"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="libopenblas"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
LICENSE_SPDX="BSD-3-Clause"

# REQUIRED: Dependencies
# gcc-fortran provides gfortran, required by the Fortran LAPACK sources
RH_DEP_PKGS="gcc-fortran"

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # Build the native library; TARGET=Z14 matches the validated build command
    make -j"$(nproc)" TARGET=Z14

    # Install into the artifact prefix
    make PREFIX="${prefix}" TARGET=Z14 install

    # Publish the artifact for consumers
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim so the wheel ships the
    # shared objects and headers alongside the Python package marker
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/libopenblas"

    # Copy the entire installed tree into the package subdirectory
    cp -r "${prefix}/." "${staging}/libopenblas/"
    rm -f "${staging}/libopenblas/env.sh" "${staging}/libopenblas/manifest.json"
    touch "${staging}/libopenblas/__init__.py"

    # Place the licence inside the package so it ships in the wheel
    _copy_license "${staging}/libopenblas"

    # Install static packaging files from SCRIPT_DIR (read-only bind-mount)
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${staging}/MANIFEST.in"

    # Build the wheel and place it where step 9 will find it
    cd "${staging}"
    python -m build --no-isolation --wheel --outdir "${OLDPWD}/dist/"
    cd "${OLDPWD}"
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    # Build and run the utest suite against the already-built library tree
    make -C utest TARGET=Z14
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
