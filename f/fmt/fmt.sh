#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : fmt
# Version       : 9.1.0
# Source repo   : https://github.com/fmtlib/fmt
# Language      : C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - Builds the native library and packages its installation as a Python wheel
#   - The Python package exposes __version__ only; no custom Python bindings
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# Package metadata and artifact declaration
# =============================================================================
PACKAGE_NAME="fmt"
PACKAGE_VERSION="${1:-9.1.0}"
PACKAGE_URL="https://github.com/fmtlib/fmt"
PROVIDES_ARTIFACT="fmt"
LICENSE_SPDX="MIT"

RH_DEP_PKGS="git gcc gcc-c++ cmake make python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ cmake make python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ cmake make python3-devel python3-pip"

# =============================================================================
# Build the C++ library and wrap the installed tree as a Python wheel
# =============================================================================
custom_install() {
    local ARTIFACT_DIR
    ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"
    local SOURCE_DIR="${PWD}"
    local PKG_VERSION_CLEAN="${PACKAGE_VERSION#v}"
    local PYTHON_PKG_DIR="${SCRIPT_DIR}/python_pkg"

    pip install --upgrade wheel build setuptools

    log_info "Building fmt C++ library and native tests..."
    cmake -S . -B build \
        -DCMAKE_INSTALL_PREFIX="${ARTIFACT_DIR}" \
        -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON \
        -DFMT_DOC=OFF \
        -DFMT_TEST=ON \
        -DFMT_INSTALL=ON || return 1
    cmake --build build --parallel "$(nproc)" || return 1
    cmake --install build || return 1

    log_info "Wrapping installed fmt library as a Python wheel..."
    rm -rf "${PYTHON_PKG_DIR}"
    mkdir -p "${PYTHON_PKG_DIR}/${PACKAGE_NAME}"
    cp -r "${ARTIFACT_DIR}/." "${PYTHON_PKG_DIR}/${PACKAGE_NAME}/"
    cp LICENSE "${PYTHON_PKG_DIR}/LICENSE"

    cp "${SCRIPT_DIR}/__init__.py" "${PYTHON_PKG_DIR}/${PACKAGE_NAME}/__init__.py" || return 1

    export WRAPPER_PACKAGE_VERSION="${PKG_VERSION_CLEAN}"
    cp "${SCRIPT_DIR}/setup.py" "${PYTHON_PKG_DIR}/setup.py" || return 1

    cp "${SCRIPT_DIR}/pyproject.toml" "${PYTHON_PKG_DIR}/pyproject.toml" || return 1

    cp "${SCRIPT_DIR}/MANIFEST.in" "${PYTHON_PKG_DIR}/MANIFEST.in" || return 1

    cd "${PYTHON_PKG_DIR}" || return 1
    # Native libraries must not be labelled as an architecture-independent wheel.
    python setup.py bdist_wheel --plat-name="linux_$(uname -m)" || return 1
    mkdir -p "${SOURCE_DIR}/dist"
    cp dist/*.whl "${SOURCE_DIR}/dist/"
    pip install dist/*.whl || return 1
    cd "${SOURCE_DIR}" || return 1

    cp "${SCRIPT_DIR}/env.sh" "${ARTIFACT_DIR}/env.sh" || return 1

    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"
}

# =============================================================================
# Run the native upstream tests
# =============================================================================
custom_test_command() {
    log_info "Running fmt upstream CTest suite..."
    ctest --test-dir build --output-on-failure --no-tests=error
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
