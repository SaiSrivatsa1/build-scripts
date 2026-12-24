#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : ml_dtypes
# Version       : v0.5.1
# Source repo   : https://github.com/jax-ml/ml_dtypes
# Tested on     : UBI:9.6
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
#   - C++ extension using bundled Eigen headers (third_party/eigen submodule)
#   - Build-system requires numpy~=2.0 and setuptools~=75.6.0 (pyproject.toml)
#   - Eigen is fetched via git submodule; no cmake/make step required
#   - C++ library with Python bindings
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="ml_dtypes"
PACKAGE_VERSION="${1:-v0.5.1}"
PACKAGE_URL="https://github.com/jax-ml/ml_dtypes"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    # Populate the Eigen submodule; third_party/eigen is empty after clone
    # because the template does not recurse submodules.
    git submodule update --init third_party/eigen

    # Install [build-system].requires declared in pyproject.toml; the template
    # builds with --no-isolation so these must be present in the build venv.
    pip install "numpy~=2.0" "setuptools~=75.6.0"
}

# CALLBACK: custom_test_command
#   cd to /tmp so the local ml_dtypes/ source directory is not on the implicit
# sys.path and does not shadow the installed wheel's _ml_dtypes_ext.so
custom_test_command() {
    pip install absl-py
    local _src="${PWD}"
    cd /tmp
    pytest "${_src}/ml_dtypes/tests"
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
