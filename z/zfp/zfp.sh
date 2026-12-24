#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : zfp
# Version       : 1.0.0
# Source repo   : https://github.com/LLNL/zfp/
# Tested on     : UBI:9.6
# Language      : Python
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
# PACKAGE_VERSION defaults to 1.0.0, overridable as $1
# =============================================================================
PACKAGE_NAME="zfp"
PACKAGE_VERSION="${1:-1.0.0}"
PACKAGE_URL="https://github.com/LLNL/zfp/"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building zfp
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ git python3-devel"
DEB_DEP_PKGS="cmake gcc g++ git python3-dev"
SLES_DEP_PKGS="cmake gcc gcc-c++ git python3-devel"

# =============================================================================
# pre_build: Install numpy/cython and build libzfp with CMake
# =============================================================================
pre_build() {
    # Install build-system requirements declared in pyproject.toml.
    if python3 -c 'import sys; sys.exit(0 if sys.version_info < (3,9) else 1)'; then
        pip install "oldest-supported-numpy"
    else
        pip install "numpy"
    fi
    pip install "cython"

    # Build libzfp so that python -m build can link against build/lib64/libzfp.so.
    # Pass PYTHON_EXECUTABLE so FindNumPy.cmake uses the venv's Python (which has numpy)
    # rather than the system Python picked up by the deprecated FindPythonInterp module.
    mkdir -p build
    cmake -S . -B build -DBUILD_ZFPY=ON -DPYTHON_EXECUTABLE="$(which python3)"
    cmake --build build --config Release
}

# =============================================================================
# custom_install: Build wheel directly (sdist path drops CMake-generated zfpy.c)
# =============================================================================
custom_install() {
    python -m build --wheel --no-isolation
}

# =============================================================================
# custom_test_command: Run CTest suite
# =============================================================================
custom_test_command() {
    cd build
    ctest .
}

# At top level ${PWD} is the parent of the checkout, so name the checkout dir explicitly.
export LD_LIBRARY_PATH="${PWD}/${PACKAGE_NAME}/build/lib64:${PWD}/${PACKAGE_NAME}/build/lib:${LD_LIBRARY_PATH}"

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
