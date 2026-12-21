#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : azure-core
# Version       : 1.33.0
# Source repo   : https://github.com/Azure/azure-sdk-for-python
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
#   - azure-core is a pure Python library (PyPI: azure-core) providing shared
#     primitives, abstractions, and helpers for Python Azure SDK clients.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags for azure-core follow 'azure-core_<version>' (e.g. azure-core_1.33.0).
#   - Tests live in sdk/core/azure-core/tests.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="azure-core"
PACKAGE_URL="https://github.com/Azure/azure-sdk-for-python"
NOARCH="true"

# Git tag for azure-core has prefix 'azure-core_'
PACKAGE_VERSION="${1:-1.33.0}"
PACKAGE_VERSION="${PACKAGE_VERSION#azure-core_}"
PACKAGE_VERSION="${PACKAGE_VERSION#v}"
PYPI_VERSION="${PACKAGE_VERSION}"

# =============================================================================
# CALLBACK: pre_clone
# Ensure PACKAGE_VERSION carries the 'azure-core_' prefix for git checkout
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" != azure-core_* ]]; then
        PACKAGE_VERSION="azure-core_${PACKAGE_VERSION}"
    fi
}

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs test dependencies and runs unit tests for azure-core.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install pytest pytest-asyncio requests aiohttp
    log_info "Running azure-core unit test suite..."
    pytest sdk/core/azure-core/tests/test_basic.py sdk/core/azure-core/tests/test_pipeline.py -v
    log_info "azure-core test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
