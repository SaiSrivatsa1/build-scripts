#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tsfresh
# Version       : 0.21.0
# Source repo   : https://github.com/blue-yonder/tsfresh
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
#   - tsfresh is a pure Python library (PyPI: tsfresh) used for automatic
#     extraction of relevant features from time series data.
#   - Pure Python wheel (py2.py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags use a 'v' prefix (e.g., v0.21.0).
#   - Test deps: pytest, pytest-cov, pytest-xdist, mock, matplotlib, seaborn, etc.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="tsfresh"
PACKAGE_URL="https://github.com/blue-yonder/tsfresh"
NOARCH="true"

# Upstream git tags use a 'v' prefix (e.g., v0.21.0)
PACKAGE_VERSION="${1:-0.21.0}"
# Strip leading 'v' for PyPI / consistency
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# CALLBACK: pre_clone
# Ensure PACKAGE_VERSION carries the 'v' prefix for git checkout
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" != v* ]]; then
        PACKAGE_VERSION="v${PACKAGE_VERSION}"
    fi
}

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip llvm-devel"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv llvm-dev"
SLES_DEP_PKGS="git python3 python3-devel python3-pip llvm-devel"

# Allow llvmlite to build against system LLVM version on Linux / s390x
export LLVM_CONFIG="$(which llvm-config 2>/dev/null || echo /usr/bin/llvm-config)"
export LLVMLITE_SKIP_LLVM_VERSION_CHECK=1

# =============================================================================
# CALLBACK: custom_test_command
# Installs test dependencies and runs the upstream pytest suite.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    export LLVMLITE_SKIP_LLVM_VERSION_CHECK=1
    pip install pytest pytest-cov mock matplotlib seaborn "dask[dataframe]>=2.9.0" distributed
    log_info "Running tsfresh test suite..."
    pytest tests/ -v
    log_info "tsfresh test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
