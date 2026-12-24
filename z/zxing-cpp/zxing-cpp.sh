#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : zxing-cpp
# Version       : v2.3.0
# Source repo   : https://github.com/zxing-cpp/zxing-cpp
# Tested on     : UBI:9.6
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to v2.3.0, overridable as $1
# =============================================================================
PACKAGE_NAME="zxing-cpp"
PACKAGE_VERSION="${1:-v2.3.0}"
PACKAGE_URL="https://github.com/zxing-cpp/zxing-cpp"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PROVIDES_ARTIFACT="zxing-cpp"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
LICENSE_SPDX="Apache-2.0"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building zxing-cpp
# =============================================================================
RH_DEP_PKGS="cmake gcc-c++ make"
DEB_DEP_PKGS="cmake g++ make"
SLES_DEP_PKGS="cmake gcc-c++ make"

# =============================================================================
# custom_install: Build and wrap zxing-cpp as a Python wheel
# =============================================================================
custom_install() {
    local prefix staging source_dir="${PWD}"
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    staging="${source_dir}/wheel_staging"

    mkdir -p "${prefix}" || return 1

    cmake -S "${source_dir}" -B "${source_dir}/build" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="${prefix}" \
        -DBUILD_SHARED_LIBS=ON \
        -DZXING_READERS=ON \
        -DZXING_WRITERS=ON \
        -DZXING_UNIT_TESTS=ON \
        -DZXING_BLACKBOX_TESTS=OFF \
        -DZXING_PYTHON_MODULE=OFF \
        -DZXING_EXAMPLES=OFF || return 1
    cmake --build "${source_dir}/build" -j"$(nproc)" || return 1
    cmake --install "${source_dir}/build" || return 1

    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    rm -rf "${staging}"
    mkdir -p "${staging}/zxing_cpp" || return 1
    cp -r "${prefix}/." "${staging}/zxing_cpp/" || return 1
    rm -f "${staging}/zxing_cpp/env.sh" "${staging}/zxing_cpp/manifest.json"
    touch "${staging}/zxing_cpp/__init__.py"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml" || return 1
    _copy_license "${staging}"
    python -m build --no-isolation --wheel --outdir dist "${staging}" || return 1
}

# =============================================================================
# custom_test_command: Run CTest suite
# =============================================================================
custom_test_command() {
    ctest --test-dir build --output-on-failure -j"$(nproc)"
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
