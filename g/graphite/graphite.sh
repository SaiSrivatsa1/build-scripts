#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : graphite
# Version       : 1.3.14
# Source repo   : https://github.com/silnrsi/graphite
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
# PACKAGE_VERSION defaults to 1.3.14, overridable as $1
# =============================================================================
PACKAGE_NAME="graphite"
PACKAGE_VERSION="${1:-1.3.14}"
PACKAGE_URL="https://github.com/silnrsi/graphite"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PROVIDES_ARTIFACT="graphite"
LICENSE_SPDX="LGPL-2.1-or-later"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building graphite
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ git make python3-devel python3-pip freetype-devel"
DEB_DEP_PKGS="git gcc g++ make cmake python3-dev python3-pip python3-venv libfreetype6-dev"
SLES_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip freetype-devel"

# =============================================================================
# CALLBACK: custom_install
# custom_install: Build C++ library and wrap as Python wheel
# =============================================================================
custom_install() {
    local GRAPHITE_ARTIFACT_DIR SOURCE_DIR="${PWD}"
    GRAPHITE_ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${GRAPHITE_ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${GRAPHITE_ARTIFACT_DIR}"
        return 0
    fi

    pip install --upgrade wheel build setuptools

    # =========================================================================
    # Build and install C++ library via CMake
    # =========================================================================
    log_info "Building graphite via CMake..."
    local BUILD_DIR="${SOURCE_DIR}/build"
    rm -rf "${BUILD_DIR}"
    mkdir -p "${BUILD_DIR}" "${GRAPHITE_ARTIFACT_DIR}"

    cmake -S "${SOURCE_DIR}" -B "${BUILD_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="${GRAPHITE_ARTIFACT_DIR}"

    cmake --build "${BUILD_DIR}" -- -j"$(nproc)"
    cmake --install "${BUILD_DIR}"

    log_info "graphite installed to ${GRAPHITE_ARTIFACT_DIR}"

    # =========================================================================
    # Copy env.sh and generate artifact manifest for downstream consumers
    # =========================================================================
    cp "${SCRIPT_DIR}/env.sh" "${GRAPHITE_ARTIFACT_DIR}/env.sh" || return 1

    generate_artifact_manifest "${GRAPHITE_ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # =========================================================================
    # Wrap the installed library as a Python wheel
    # =========================================================================
    mkdir -p "${SOURCE_DIR}/python_package/graphite"
    cp -aL "${GRAPHITE_ARTIFACT_DIR}/." "${SOURCE_DIR}/python_package/graphite/" || return 1

    # Remove artifact metadata files from wheel payload
    rm -f "${SOURCE_DIR}/python_package/graphite/env.sh" "${SOURCE_DIR}/python_package/graphite/manifest.json"

    # Copy separate packaging files
    cp "${SCRIPT_DIR}/__init__.py" "${SOURCE_DIR}/python_package/graphite/__init__.py" || return 1
    cp "${SCRIPT_DIR}/setup.py" "${SOURCE_DIR}/setup.py" || return 1
    cp "${SCRIPT_DIR}/MANIFEST.in" "${SOURCE_DIR}/MANIFEST.in" || return 1
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml" || return 1

    if [[ -f "${SOURCE_DIR}/LICENSE" ]]; then
        : # The wrapper license is already at the required path.
    elif [[ -f "${SOURCE_DIR}/COPYING" ]]; then
        cp "${SOURCE_DIR}/COPYING" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    elif [[ -f "${GRAPHITE_ARTIFACT_DIR}/LICENSE" ]]; then
        cp "${GRAPHITE_ARTIFACT_DIR}/LICENSE" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    elif [[ -f "${SCRIPT_DIR}/LICENSE" ]]; then
        cp "${SCRIPT_DIR}/LICENSE" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    else
        log_warn "No license file available for wrapper package"
    fi

    log_info "Building Python wheel..."
    python -m build --wheel --no-isolation --outdir "${SOURCE_DIR}/dist" "${SOURCE_DIR}"

    # Install the wheel into the environment
    pip install "${SOURCE_DIR}/dist/"*.whl

    log_info "graphite wheel built and installed successfully."
}

# =============================================================================
# CALLBACK: pre_test
# Install the dependency used by tests/fnttxtrender in the test virtualenv.
# =============================================================================
pre_test() {
    python3 -m pip install fonttools
}

# =============================================================================
# CALLBACK: custom_test_command
# custom_test_command: Run upstream graphite test suite via ctest
# =============================================================================
custom_test_command() {
    # CMake cached the build virtualenv's interpreter during custom_install.
    # Regenerate the test commands with the active test virtualenv's Python.
    local test_python
    test_python="$(python3 -c 'import sys; print(sys.executable)')" || return $?
    "${test_python}" -c 'from fontTools.ttLib import TTFont' || return $?
    cmake -S "${PWD}" -B "${PWD}/build" \
        -DPYTHON_EXECUTABLE="${test_python}" || return $?

    log_info "Running upstream graphite tests via ctest..."
    (
        cd "${PWD}/build" || exit $?
        ctest --output-on-failure
    ) || return $?

    # Smoke test Python wrapper import
    python3 -c "import graphite; print('graphite version:', graphite.__version__)" || return $?
    log_info "All graphite tests passed."
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
