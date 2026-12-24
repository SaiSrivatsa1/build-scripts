#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : cpp-expected
# Version       : v1.1.0
# Source repo   : https://github.com/TartanLlama/expected
# Tested on     : UBI:9.6
# Language      : C++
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
# PACKAGE_VERSION defaults to v1.1.0, overridable as $1
# =============================================================================
PACKAGE_NAME="cpp-expected"
PACKAGE_VERSION="${1:-v1.1.0}"
PACKAGE_URL="https://github.com/TartanLlama/expected"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
PROVIDES_ARTIFACT="cpp-expected"
# Build Configuration
LICENSE_SPDX="CC0-1.0"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building cpp-expected
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ git make python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make cmake python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_install
# custom_install: Build C++ library and wrap as Python wheel
# =============================================================================
custom_install() {
    local CPP_EXPECTED_ARTIFACT_DIR SOURCE_DIR="${PWD}"
    CPP_EXPECTED_ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${CPP_EXPECTED_ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${CPP_EXPECTED_ARTIFACT_DIR}"
        return 0
    fi

    pip install --upgrade wheel build setuptools

    # =========================================================================
    # Build and install C++ library via CMake
    # =========================================================================
    log_info "Building cpp-expected (header-only) via CMake..."
    local BUILD_DIR="${SOURCE_DIR}/build"
    rm -rf "${BUILD_DIR}"
    mkdir -p "${BUILD_DIR}" "${CPP_EXPECTED_ARTIFACT_DIR}"

    cmake -S "${SOURCE_DIR}" -B "${BUILD_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DEXPECTED_BUILD_TESTS=ON \
        -DCMAKE_INSTALL_PREFIX="${CPP_EXPECTED_ARTIFACT_DIR}"

    cmake --build "${BUILD_DIR}" -- -j"$(nproc)"
    cmake --install "${BUILD_DIR}"

    log_info "cpp-expected installed to ${CPP_EXPECTED_ARTIFACT_DIR}"

    # =========================================================================
    # Copy env.sh and generate artifact manifest for downstream consumers
    # =========================================================================
    cp "${SCRIPT_DIR}/env.sh" "${CPP_EXPECTED_ARTIFACT_DIR}/env.sh" || return 1

    generate_artifact_manifest "${CPP_EXPECTED_ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # =========================================================================
    # Wrap the installed library as a Python wheel
    # =========================================================================
    mkdir -p "${SOURCE_DIR}/python_package/cpp_expected"
    cp -aL "${CPP_EXPECTED_ARTIFACT_DIR}/." "${SOURCE_DIR}/python_package/cpp_expected/" || return 1

    # Remove artifact metadata files from wheel payload
    rm -f "${SOURCE_DIR}/python_package/cpp_expected/env.sh" "${SOURCE_DIR}/python_package/cpp_expected/manifest.json"

    # Copy separate packaging files
    cp "${SCRIPT_DIR}/__init__.py" "${SOURCE_DIR}/python_package/cpp_expected/__init__.py" || return 1
    cp "${SCRIPT_DIR}/setup.py" "${SOURCE_DIR}/setup.py" || return 1
    cp "${SCRIPT_DIR}/MANIFEST.in" "${SOURCE_DIR}/MANIFEST.in" || return 1
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml" || return 1

    if [[ -f "${SOURCE_DIR}/COPYING" ]]; then
        cp "${SOURCE_DIR}/COPYING" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    elif [[ -f "${CPP_EXPECTED_ARTIFACT_DIR}/LICENSE" ]]; then
        cp "${CPP_EXPECTED_ARTIFACT_DIR}/LICENSE" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    elif [[ -f "${SCRIPT_DIR}/LICENSE" ]]; then
        cp "${SCRIPT_DIR}/LICENSE" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    else
        log_warn "No license file available for wrapper package"
    fi

    log_info "Building Python wheel..."
    python -m build --wheel --no-isolation --outdir "${SOURCE_DIR}/dist" "${SOURCE_DIR}"

    # Install the wheel into the environment
    pip install "${SOURCE_DIR}/dist/"*.whl

    log_info "cpp-expected wheel built and installed successfully."
}

# =============================================================================
# CALLBACK: custom_test_command
# custom_test_command: Run upstream cpp-expected test suite via ctest
# =============================================================================
custom_test_command() {
    log_info "Running upstream cpp-expected tests via ctest..."
    cd "${PWD}/build"
    ctest --output-on-failure
    cd "${OLDPWD}"

    # Smoke test Python wrapper import
    python3 -c "import cpp_expected; print('cpp-expected version:', cpp_expected.__version__)"

    log_info "All cpp-expected tests passed."
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
