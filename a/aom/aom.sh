#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aom
# Version       : v3.6.0
# Source repo   : https://aomedia.googlesource.com/aom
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

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="aom"
PACKAGE_VERSION="${1:-v3.6.0}"
PACKAGE_URL="https://aomedia.googlesource.com/aom"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PROVIDES_ARTIFACT="aom"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
ARTIFACT_VERSION="${ARTIFACT_VERSION//_/.}"
LICENSE_SPDX="BSD-2-Clause"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make cmake python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip"

# =============================================================================
# CALLBACK: post_clone
# Apply aom patch after checkout
# =============================================================================
post_clone() {
    log_info "Applying aom patch..."
    git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
}

# =============================================================================
# CALLBACK: custom_install
# Replaces the default install step: build libaom with CMake, install it to the
# artifact directory, then package it as a Python wheel
# =============================================================================
custom_install() {
    local prefix staging pc source_dir="${PWD}"
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    staging="${source_dir}/wheel_staging"

    mkdir -p "${prefix}" || return 1
    # The checkout's own build/ directory holds cmake modules, so build elsewhere
    cmake -S . -B cmake_build -DCMAKE_INSTALL_PREFIX="${prefix}" -DCONFIG_BIG_ENDIAN=1 -DCONFIG_REALTIME_ONLY=1 || return 1
    cmake --build cmake_build -j"$(nproc)" || return 1
    mkdir -p "${LIBAOM_TEST_DATA_PATH}" || return 1
    cmake --build cmake_build --target testdata || return 1
    cmake --install cmake_build || return 1

    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    rm -rf "${staging}"
    mkdir -p "${staging}/aom" || return 1
    cp -r "${prefix}/." "${staging}/aom/" || return 1
    rm -f "${staging}/aom/env.sh" "${staging}/aom/manifest.json"
    # Resolve the wheel's install prefix relative to the staged aom.pc.
    for pc in "${staging}"/aom/lib*/pkgconfig/aom.pc; do
        [[ -f "${pc}" ]] || continue
        sed -i 's|^prefix=.*|prefix=${pcfiledir}/../..|' "${pc}" || return 1
    done
    touch "${staging}/aom/__init__.py"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in" || return 1
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml" || return 1
    _copy_license "${staging}"
    python -m build --no-isolation --wheel --outdir dist "${staging}" || return 1
}

# =============================================================================
# CALLBACK: custom_test_command
# Run the libaom test suite
# =============================================================================
custom_test_command() {
    ./cmake_build/test_libaom
}

# test_libaom reads its input clips from here; the testdata target downloads them
export LIBAOM_TEST_DATA_PATH="${HOME}/aom_testdata"

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
