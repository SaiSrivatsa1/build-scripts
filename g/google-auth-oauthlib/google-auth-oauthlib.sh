#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : google-auth-oauthlib
# Version       : v0.5.2
# Source repo   : https://github.com/googleapis/google-auth-library-python-oauthlib
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="google-auth-oauthlib"
PACKAGE_VERSION="${1:-v0.5.2}"
PACKAGE_URL="https://github.com/googleapis/google-auth-library-python-oauthlib"

NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="python3-pip"
DEB_DEP_PKGS="python3-pip"
SLES_DEP_PKGS="python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."

    pip install \
        mock \
        click

    log_info "Running unit tests..."

    set -o pipefail

    pytest tests/unit \
        --deselect=tests/unit/test_flow.py::TestInstalledAppFlow::test_run_local_server_code_verifier \
        | tee testlog.txt
}

# =============================================================================
# Source the Python template
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
