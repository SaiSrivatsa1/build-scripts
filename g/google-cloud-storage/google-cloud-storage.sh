#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : google-cloud-storage
# Version       : 2.7.0
# Source repo   : https://github.com/googleapis/python-storage
# Target        : UBI 9.6 / s390x (target validation pending)
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
# Reference     : devtest_notes/g/google-cloud-storage/README.md
#
# Disclaimer    : This script has been tested in root mode on the given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact the "Maintainer" of this script.
# -----------------------------------------------------------------------------

# Get script directory for patch lookup and template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to v2.7.0, overridable as $1 with or without v
# =============================================================================
PACKAGE_NAME="google-cloud-storage"
PACKAGE_VERSION="${1:-v2.7.0}"
PACKAGE_VERSION="v${PACKAGE_VERSION#v}"
PYPI_VERSION="${PACKAGE_VERSION#v}"
PACKAGE_URL="https://github.com/googleapis/python-storage"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# curl retrieves the patch when it is not available locally
# =============================================================================
RH_DEP_PKGS="git curl python3-devel python3-pip"
DEB_DEP_PKGS="git curl python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git curl python3-devel python3-pip"

# =============================================================================
# CALLBACK: post_clone
# Apply the v2.7.0 unit test fixes after checkout
# =============================================================================
post_clone() {
    # Mock ADC in three unit tests that otherwise require real credentials;
    # supply seek's required offset for Python 3.12. No library code changes.
    log_info "Applying patch for offline unit tests and Python 3.12 compatibility..."
    local PATCH_FILE="${SCRIPT_DIR}/patches/google-cloud-storage_v2.7.0.patch"
    local PATCH_URL="https://raw.githubusercontent.com/linux-on-ibm-z/build-scripts/main/g/google-cloud-storage/patches/google-cloud-storage_v2.7.0.patch"

    if [[ -f "$PATCH_FILE" ]]; then
        log_info "Applying local patch from ${PATCH_FILE}..."
        git apply --ignore-whitespace "$PATCH_FILE"
    else
        log_info "Fetching patch from ${PATCH_URL}..."
        curl -sSL "$PATCH_URL" | git apply --ignore-whitespace -
    fi
}

# =============================================================================
# CALLBACK: pre_test
# Install test prerequisites before the test phase
# =============================================================================
pre_test() {
    python -m pip install 'pytest<8' mock
}

# =============================================================================
# CALLBACK: custom_test_command
# Run the offline unit suites instead of integration tests
# =============================================================================
custom_test_command() {
    # Unit suites need no Google Cloud account or service credentials.
    python -m pytest tests/unit -o "addopts=" -q
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
