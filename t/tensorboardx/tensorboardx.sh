#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tensorboardx
# Version       : 2.2
# Source repo   : https://github.com/lanpa/tensorboardX
# Tested on     : UBI:9.6
# Language      : Python
# Ci-Check      : True
# Script License: Apache License, Version 2 or later
# Maintainer    : Build Scripts Team <build-scripts@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - tensorboardX is a pure Python library (PyPI: tensorboardX) that enables
#     PyTorch (and other frameworks) to log data for visualization in
#     TensorBoard without a TensorFlow dependency.
#   - Pure Python wheel (py2.py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: numpy, protobuf>=3.8.0.
#   - Upstream git tags use a 'v' prefix (e.g., v2.2); the bare version
#     (e.g., 2.2) is used for the PyPI install.
#   - Tests: pytest tests/ -x -q.
#   - Tracking issue: LOZPY-TBD
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="tensorboardx"
PACKAGE_URL="https://github.com/lanpa/tensorboardX"
NOARCH="true"
PYPI_NAME="tensorboardX"

# Upstream git tags use a 'v' prefix (e.g., v2.2).
PACKAGE_VERSION="${1:-2.2}"
# Strip leading 'v' so we work with a bare number (e.g., 2.2)
PACKAGE_VERSION="${PACKAGE_VERSION#v}"
# Pin PYPI_VERSION now, before pre_clone adds the 'v' prefix for git checkout.
PYPI_VERSION="${PACKAGE_VERSION}"

# =============================================================================
# CALLBACK: pre_clone
# Add the 'v' prefix required by the upstream git tag (e.g., 2.2 → v2.2).
# =============================================================================
pre_clone() {
    PACKAGE_VERSION="v${PACKAGE_VERSION}"
}

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs runtime and test dependencies then runs the tensorboardX test suite.
# Expected: all tests pass on Python 3.10+.
# =============================================================================
custom_test_command() {
    log_info "Installing tensorboardX test dependencies..."
    pip install pytest "numpy" "protobuf>=3.8.0"
    log_info "Running tensorboardX test suite..."
    pytest tests/ -x -q
    log_info "tensorboardX test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
