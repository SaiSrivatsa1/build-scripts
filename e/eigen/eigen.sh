#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : eigen
# Version       : 3.4.0
# Source repo   : https://gitlab.com/libeigen/eigen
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
# PACKAGE_VERSION defaults to 3.4.0, overridable as $1
# =============================================================================
PACKAGE_NAME="eigen"
PACKAGE_VERSION="${1:-3.4.0}"
PACKAGE_URL="https://gitlab.com/libeigen/eigen"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PROVIDES_ARTIFACT="eigen"
ARTIFACT_VERSION="${PACKAGE_VERSION}"
# _copy_license searches ${PWD} for this name; upstream ships COPYING.MPL2
LICENSE_FILE="COPYING.MPL2"
LICENSE_SPDX="MPL-2.0"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building eigen
# =============================================================================
RH_DEP_PKGS="cmake gcc-c++ make"
DEB_DEP_PKGS="cmake g++ make"
SLES_DEP_PKGS="cmake gcc-c++ make"

# =============================================================================
# post_clone: Apply local patch after clone
# =============================================================================
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# =============================================================================
# custom_install: Build and wrap eigen as a Python wheel
# =============================================================================
custom_install() {
    local prefix staging source_dir="${PWD}"
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    staging="${source_dir}/wheel_staging"

    mkdir -p "${prefix}" || return 1
    mkdir -p "${source_dir}/cmake_build" || return 1
    cmake -S "${source_dir}" -B "${source_dir}/cmake_build" \
        -DCMAKE_INSTALL_PREFIX="${prefix}" \
        -DEIGEN_BUILD_DOC=OFF || return 1
    cmake --install "${source_dir}/cmake_build" --component Devel || return 1

    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    rm -rf "${staging}"
    mkdir -p "${staging}/eigen" || return 1
    cp -r "${prefix}/." "${staging}/eigen/" || return 1
    rm -f "${staging}/eigen/env.sh" "${staging}/eigen/manifest.json"
    touch "${staging}/eigen/__init__.py"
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
    # Eigen's template-heavy tests can exhaust memory when Python builds overlap.
    local build_jobs="${EIGEN_BUILD_JOBS:-1}"
    local test_jobs="${EIGEN_TEST_JOBS:-1}"
    if [[ ! "${build_jobs}" =~ ^[1-9][0-9]*$ || ! "${test_jobs}" =~ ^[1-9][0-9]*$ ]]; then
        log_error "EIGEN_BUILD_JOBS and EIGEN_TEST_JOBS must be positive integers"
        return 1
    fi
    mkdir -p build && cd build || return 1
    cmake .. || return 1
    cmake --build . --target buildtests --parallel "${build_jobs}" || return 1
    ctest --parallel "${test_jobs}" --output-on-failure --no-compress-output -T test
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
