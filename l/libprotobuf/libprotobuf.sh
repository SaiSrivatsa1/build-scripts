#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libprotobuf
# Version       : v4.25.3
# Source repo   : https://github.com/protocolbuffers/protobuf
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
# =============================================================================
PACKAGE_NAME="libprotobuf"
PACKAGE_VERSION="${1:-v4=5.28.0}"
PACKAGE_URL="https://github.com/protocolbuffers/protobuf"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
PROVIDES_ARTIFACT="libprotobuf"
# Build Configuration
LICENSE_SPDX="BSD-3-Clause"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building libprotobuf
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ git make python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make cmake python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make cmake python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_install
# custom_install: Build C++ library via CMake and wrap as Python wheel
# =============================================================================
custom_install() {
    local ARTIFACT_DIR
    ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${ARTIFACT_DIR}"
        return 0
    fi

    pip install --upgrade wheel build setuptools

    # Initialize submodules (abseil-cpp and other bundled deps)
    log_info "Initialising git submodules..."
    git submodule update --init --recursive

    # =========================================================================
    # Build and install C++ library via CMake
    # =========================================================================
    log_info "Building libprotobuf C++ library..."
    local BUILD_DIR="${PWD}/build"
    rm -rf "${BUILD_DIR}"
    mkdir -p "${BUILD_DIR}"
    mkdir -p "${ARTIFACT_DIR}"

    cmake -S . -B "${BUILD_DIR}" \
        -DCMAKE_INSTALL_PREFIX="${ARTIFACT_DIR}" \
        -DCMAKE_CXX_STANDARD=17 \
        -DBUILD_SHARED_LIBS=OFF \
        -Dprotobuf_BUILD_TESTS=OFF \
        -Dprotobuf_USE_ZLIB=OFF \
        -DCMAKE_BUILD_TYPE=Release

    cmake --build "${BUILD_DIR}" -- -j"$(nproc)"
    cmake --install "${BUILD_DIR}"

    log_info "libprotobuf C++ library installed to ${ARTIFACT_DIR}"

    # =========================================================================
    # Wrap the installed library as a Python wheel
    # =========================================================================
    # Strip leading 'v' to get a clean PEP-440 version (e.g. v5.28.0 -> 5.28.0)
    local PKG_VERSION_CLEAN="${PACKAGE_VERSION#v}"

    local PYTHON_PKG_DIR="${SCRIPT_DIR}/python_pkg"
    rm -rf "${PYTHON_PKG_DIR}"
    mkdir -p "${PYTHON_PKG_DIR}/${PACKAGE_NAME}"

    # Copy installed library tree into the Python package directory
    cp -r "${ARTIFACT_DIR}/." "${PYTHON_PKG_DIR}/${PACKAGE_NAME}/"

    # Python package init — expose __version__ for easy verification
    cat > "${PYTHON_PKG_DIR}/${PACKAGE_NAME}/__init__.py" << EOF
__version__ = "${PKG_VERSION_CLEAN}"
EOF

    # Copy license
    if [[ -f "LICENSE" ]]; then
        cp "LICENSE" "${PYTHON_PKG_DIR}/LICENSE"
    fi

    log_info "Generating Python packaging files..."

    # setup.py — copies library tree into site-packages on install
    cat > "${PYTHON_PKG_DIR}/setup.py" << EOF
from setuptools import setup, find_packages
from setuptools.command.install import install
import os
from shutil import copytree

class InstallWithLibs(install):
    def run(self):
        install.run(self)
        lib_src = os.path.join(os.path.dirname(__file__), "${PACKAGE_NAME}")
        lib_dst = os.path.join(self.install_lib, "${PACKAGE_NAME}")
        copytree(lib_src, lib_dst, dirs_exist_ok=True)

setup(
    name="${PACKAGE_NAME}",
    version="${PKG_VERSION_CLEAN}",
    packages=find_packages(),
    include_package_data=True,
    cmdclass={"install": InstallWithLibs},
)
EOF

    cat > "${PYTHON_PKG_DIR}/pyproject.toml" << EOF
[build-system]
requires = ["setuptools", "wheel"]
build-backend = "setuptools.build_meta"
EOF

    cat > "${PYTHON_PKG_DIR}/MANIFEST.in" << EOF
recursive-include ${PACKAGE_NAME} *
EOF

    log_info "Building Python wheel..."
    cd "${PYTHON_PKG_DIR}"
    python setup.py bdist_wheel

    # Copy wheel into dist/ in the source tree for template post-processing
    mkdir -p "${OLDPWD}/dist"
    cp dist/*.whl "${OLDPWD}/dist/"
    cd "${OLDPWD}"

    # Install the wheel so tests and downstream builds can import libprotobuf
    pip install "${PYTHON_PKG_DIR}/dist/"*.whl

    # Set environment variables for the current build session
    local PROTO_BASE
    PROTO_BASE="$(python3 -c "import libprotobuf, os; print(os.path.dirname(libprotobuf.__file__))")"
    export PROTOBUF_BIN="${PROTO_BASE}/bin"
    export PROTOBUF_LIB="${PROTO_BASE}/lib"
    export PROTOBUF_INCLUDE="${PROTO_BASE}/include"
    export CFLAGS="-I${PROTOBUF_INCLUDE} ${CFLAGS:-}"
    export CXXFLAGS="-I${PROTOBUF_INCLUDE} ${CXXFLAGS:-}"
    export CPPFLAGS="-I${PROTOBUF_INCLUDE} ${CPPFLAGS:-}"
    export LDFLAGS="-L${PROTOBUF_LIB} ${LDFLAGS:-}"
    export LIBRARY_PATH="${PROTOBUF_LIB}:${LIBRARY_PATH:-}"
    export LD_LIBRARY_PATH="${PROTOBUF_LIB}:${LD_LIBRARY_PATH:-}"
    export PKG_CONFIG_PATH="${PROTOBUF_LIB}/pkgconfig:${PKG_CONFIG_PATH:-}"
    export PATH="${PROTOBUF_BIN}:${PATH}"

    # =========================================================================
    # Generate env.sh for downstream artifact consumers
    # =========================================================================
    cat > "${ARTIFACT_DIR}/env.sh" << EOF
# libprotobuf ${PACKAGE_VERSION} environment
# Generated by build script

export PROTOBUF_PREFIX="${ARTIFACT_DIR}"
export PATH="${ARTIFACT_DIR}/bin:\${PATH}"
export LD_LIBRARY_PATH="${ARTIFACT_DIR}/lib:\${LD_LIBRARY_PATH:-}"
export LIBRARY_PATH="${ARTIFACT_DIR}/lib:\${LIBRARY_PATH:-}"
export CFLAGS="-I${ARTIFACT_DIR}/include \${CFLAGS:-}"
export CXXFLAGS="-I${ARTIFACT_DIR}/include \${CXXFLAGS:-}"
export CPPFLAGS="-I${ARTIFACT_DIR}/include \${CPPFLAGS:-}"
export LDFLAGS="-L${ARTIFACT_DIR}/lib \${LDFLAGS:-}"
export CPATH="${ARTIFACT_DIR}/include:\${CPATH:-}"
export PKG_CONFIG_PATH="${ARTIFACT_DIR}/lib/pkgconfig:\${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${ARTIFACT_DIR}:\${CMAKE_PREFIX_PATH:-}"
EOF

    # Generate artifact manifest
    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    log_info "libprotobuf installed to ${ARTIFACT_DIR}"
}

# =============================================================================
# CALLBACK: custom_test_command
# custom_test_command: Run upstream protobuf C++ test suite via ctest
# =============================================================================
custom_test_command() {
    log_info "Re-sourcing libprotobuf environment for tests..."
    local PROTO_BASE
    PROTO_BASE="$(python3 -c "import libprotobuf, os; print(os.path.dirname(libprotobuf.__file__))")"
    export PROTOBUF_LIB="${PROTO_BASE}/lib"
    export PROTOBUF_INCLUDE="${PROTO_BASE}/include"
    export LD_LIBRARY_PATH="${PROTOBUF_LIB}:${LD_LIBRARY_PATH:-}"

    log_info "Running upstream protobuf tests via ctest..."
    cd build
    ctest --output-on-failure
    cd "${OLDPWD}"

    log_info "All libprotobuf tests passed."
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
