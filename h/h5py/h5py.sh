#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : h5py
# Version       : 3.14.0
# Source repo   : https://github.com/h5py/h5py
# Tested on     : UBI:9.8
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Sai-Sindhuri-Avulamanda <Sai.Sindhuri.Avulamanda@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - HDF5 is consumed as a BUILD_DEPS artifact from h/hdf5/hdf5.sh
#   - The endianness fix for s390x is applied directly in _src_clone/
#   - setuptools >=77 required for PEP 639 SPDX license field in pyproject.toml
#   - Cython-based Python library from h5py
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="h5py"
PACKAGE_VERSION="${1:-3.14.0}"
PACKAGE_URL="https://github.com/h5py/h5py"

# OPTIONAL: Build configuration
BUILD_DEPS="hdf5"

# REQUIRED: Dependencies
RH_DEP_PKGS=""

# OPTIONAL: Build configuration
# h5py 3.14 pyproject.toml uses PEP 639 SPDX-string `license = "BSD-3-Clause"`
# which requires setuptools >=77; override the template's default <70 pin.
SETUPTOOLS_VERSION=">=77,<82"

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# CALLBACK: pre_build
#   Install [build-system].requires not provided by the template bootstrap;
# required because the template uses --no-isolation.
pre_build() {
    pip install "Cython>=0.29.31,<4" "numpy>=2.0.0,<3" pkgconfig
}

# CALLBACK: pre_test
#   pytest.ini declares `required_plugins = pytest-mpi` (line 6), so pytest
# aborts at startup without it.
pre_test() {
    pip install pytest-mpi
}

# CALLBACK: custom_test_command
#   Run from /tmp so Python does not shadow the installed wheel with the
# source checkout's h5py/ directory (h5py/__init__.py:28-29 raises
# "You cannot import h5py from inside the install directory" otherwise).
custom_test_command() {
    cd /tmp && pytest --pyargs h5py
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
