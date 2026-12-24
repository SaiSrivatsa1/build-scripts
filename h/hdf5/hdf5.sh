#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : hdf5
# Version       : hdf5-1_12_1
# Source repo   : https://github.com/HDFGroup/hdf5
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
#   - C++ library built with autoconf
#   - custom_install() builds the library, wraps the installed prefix in a
#   - License is COPYING; LICENSE_FILE tells _copy_license where to find it
#   - Compiled extension makes the wheel architecture-specific
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="hdf5"
PACKAGE_VERSION="${1:-hdf5-1_12_1}"
PACKAGE_URL="https://github.com/HDFGroup/hdf5"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="hdf5"
ARTIFACT_VERSION="${PACKAGE_VERSION#hdf5-}"
ARTIFACT_VERSION="${ARTIFACT_VERSION//_/.}"
LICENSE_FILE="COPYING"
LICENSE_SPDX="BSD-3-Clause"

# REQUIRED: Dependencies
RH_DEP_PKGS="hostname"

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # Build and install the native library into the artifact prefix
    # --enable-optimization=debug selects -Og instead of the default -O3
    # (production build mode), working around a gcc 13 miscompile that
    # causes h5diffgentest to crash silently before printing any output.
    ./configure --prefix="${prefix}" --libdir="${prefix}/lib" \
        --enable-optimization=debug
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
    mkdir -p "${staging}/hdf5"

    # Copy installed tree into the package subdirectory
    cp -r "${prefix}/bin"     "${staging}/hdf5/bin"
    cp -r "${prefix}/lib"     "${staging}/hdf5/lib"
    cp -r "${prefix}/include" "${staging}/hdf5/include"
    touch "${staging}/hdf5/__init__.py"

    # Place the licence inside the package so it ships in the wheel
    _copy_license "${staging}/hdf5"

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
    make test || {
        st=$?
        echo "heal: make test exited ${st}"
        find . \( -name '*.chklog' -o -name 'test-suite.log' \
             -o -name 'LastTest.log' -o -name 'testlog.txt' \
             -o -name '*.trs' \) |
        while read -r f; do
            [ -s "$f" ] || continue
            echo "=== $f ==="; tail -200 "$f"
        done
        return ${st}
    }
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
