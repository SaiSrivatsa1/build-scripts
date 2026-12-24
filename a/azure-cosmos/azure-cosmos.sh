#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : azure-cosmos
# Version       : 4.9.0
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
#   - azure-cosmos is the Microsoft Azure Cosmos DB client library for Python.
#     It provides a Python interface for interacting with Azure Cosmos DB APIs.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: azure-core>=1.30.0, typing-extensions>=4.6.0.
#   - Source lives inside the azure-sdk-for-python monorepo at
#     sdk/cosmos/azure-cosmos/. The git tag is azure-cosmos_4.9.0 (no 'v' prefix).
#   - Tests: pytest sdk/cosmos/azure-cosmos/tests/
#     Several test files require a live Azure Cosmos DB endpoint and are excluded
#     in CI (no outbound connectivity to Azure services):
#       - test_crud_tests.py, test_query.py, test_session.py: require endpoint.
#     Unit tests (test_unit/) run cleanly without a live endpoint.
#   - Tracking issue: LOZPY-XXX
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="azure-cosmos"
PACKAGE_URL="https://github.com/Azure/azure-sdk-for-python"
NOARCH="true"

# Upstream git tag format: azure-cosmos_4.9.0 (no 'v' prefix)
PACKAGE_VERSION="${1:-4.9.0}"
# Strip leading 'v' if caller passes v4.9.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_clone
# The azure-sdk-for-python repo is a large monorepo. Use sparse checkout to
# fetch only the azure-cosmos SDK subtree, keeping clone time and disk usage low.
# The git tag for azure-cosmos 4.9.0 is azure-cosmos_4.9.0.
# =============================================================================
pre_clone() {
    # Preserve the bare version for PyPI install before overwriting PACKAGE_VERSION
    # with the monorepo git tag (azure-cosmos_4.9.0).
    PYPI_VERSION="${PACKAGE_VERSION}"
    GIT_TAG="azure-cosmos_${PACKAGE_VERSION}"
    log_info "Will clone azure-sdk-for-python at tag ${GIT_TAG} (sparse: sdk/cosmos/azure-cosmos)."
    PACKAGE_VERSION="${GIT_TAG}"
}

# =============================================================================
# CALLBACK: custom_test_command
# Runs only the offline unit tests under sdk/cosmos/azure-cosmos/tests/test_unit/
# to avoid requiring a live Azure Cosmos DB endpoint.
# Integration/E2E tests (test_crud_tests.py, test_query.py, test_session.py,
# test_change_feed.py, etc.) are skipped — they require ACCOUNT_URI and
# ACCOUNT_KEY environment variables pointing to a running Cosmos DB instance.
# Expected: all unit tests pass on Python 3.10, 3.11, 3.12, 3.13, and 3.14.
# =============================================================================
custom_test_command() {
    log_info "Installing azure-cosmos test dependencies..."
    pip install pytest pytest-asyncio aiohttp azure-core typing-extensions
    log_info "Test dependencies installed."

    log_info "Running azure-cosmos offline unit test suite..."
    pytest sdk/cosmos/azure-cosmos/tests/test_unit/ -v
    log_info "azure-cosmos unit test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
