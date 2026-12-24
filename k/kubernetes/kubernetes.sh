#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : kubernetes
# Version       : v35.0.0
# Source repo   : https://github.com/kubernetes-client/python
# Tested on     : UBI:9.8
# Language      : Python
# Script License: Apache License, Version 2 or later
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="kubernetes"
PACKAGE_VERSION="${1:-v35.0.0}"
PACKAGE_URL="https://github.com/kubernetes-client/python"

NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."

    pip install \
        pytest \
        pytest-benchmark

    log_info "Running tests..."

    set -o pipefail

    PYTHONPATH="${PWD}" \
    python -m pytest \
        kubernetes \
        --import-mode=importlib \
        --ignore=.venv-test \
        -ra \
        2>&1 | tee testlog.txt
}

# =============================================================================
# Source the Python template
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
