#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : contourpy
# Version       : v1.3.1
# Source repo   : https://github.com/contourpy/contourpy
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
#
# Notes:
#   - contourpy contains a native C++ extension (pybind11-based, meson-python build)
#   - Requires Python >=3.10; community-supported on 3.10, 3.11, 3.12, 3.13
#   - Python 3.14 is NOT supported by this release (1.3.1 predates 3.14 support)
#   - Upstream version tag is "v1.3.1"
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to v1.3.1, overridable as $1
# =============================================================================
PACKAGE_NAME="contourpy"
PACKAGE_VERSION="${1:-v1.3.1}"
PACKAGE_URL="https://github.com/contourpy/contourpy"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building contourpy
# =============================================================================
RH_DEP_PKGS="gcc gcc-c++ git python3-devel python3-pip"
DEB_DEP_PKGS="gcc g++ git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="gcc gcc-c++ git python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_build
# meson-python and ninja must be present in the build venv before the wheel
# build starts; pybind11 is installed for the build backend to detect it
# =============================================================================
pre_build() {
    python -m pip install "meson-python>=0.13" pybind11 "ninja==1.10.2"
}

# =============================================================================
# CALLBACK: pre_test
# Capture C++ stdout in the internal cache tests (upstream test-no-images extra)
# =============================================================================
pre_test() {
    python -m pip install wurlitzer
}

# =============================================================================
# CALLBACK: custom_test_command
# Use upstream's non-image test selection to exclude optional rendering tests
# =============================================================================
custom_test_command() {
    python -m pytest tests/ -x -q \
        -k "not image" \
        -p no:cov
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
