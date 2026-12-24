#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : google-cloud-core
# Version       : v2.3.2
# Source repo   : https://github.com/googleapis/python-cloud-core
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="google-cloud-core"
PACKAGE_VERSION="${1:-v2.3.2}"
PACKAGE_URL="https://github.com/googleapis/python-cloud-core"

NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Run unit tests directly and skip tests requiring grpcio.
# =============================================================================
custom_test_command() {
    log_info "Running pytest..."

    set -o pipefail

    pytest tests/unit \
        --deselect=tests/unit/test__helpers.py::Test_make_secure_channel::test_it \
        --deselect=tests/unit/test__helpers.py::Test_make_secure_channel::test_extra_options \
        | tee testlog.txt
}

# =============================================================================
# Source the Python template to execute the build and test workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
