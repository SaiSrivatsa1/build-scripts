#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : botocore
# Version       : 1.38.17
# Source repo   : https://github.com/boto/botocore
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
#   - botocore is the low-level, data-driven core of boto3 and the AWS CLI,
#     providing the foundation for all AWS service interactions in Python.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: jmespath>=0.7.1,<2.0.0; python-dateutil>=2.1,<3.0.0;
#     urllib3>=1.25.4,<3 (!=2.2.0 on Python>=3.10).
#   - Upstream git tags have no 'v' prefix (e.g., 1.38.17).
#   - Tests: pytest tests/unit tests/functional → ~73954 passed, 105 skipped
#     on Python 3.11 and 3.12.
#     tests/integration/ is excluded — those tests require live AWS credentials
#     and a network-accessible AWS environment; all 164 failures and 69 errors
#     in the devtest full run were exclusively from tests/integration/.
#   - Test dep: jsonschema is required by tests/functional/ for model validation.
#   - Tracking issue: LOZPY-213
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="botocore"
PACKAGE_URL="https://github.com/boto/botocore"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 1.38.17)
PACKAGE_VERSION="${1:-1.38.17}"
# Strip leading 'v' if caller passes v1.38.17 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs jsonschema (required by tests/functional/ for AWS service model
# validation, pinned to the version in requirements-dev.txt), then runs only
# unit and functional tests. tests/integration/ is excluded — those tests
# require live AWS credentials and will fail in CI environments.
# Expected: ~73954 passed, ~105 skipped on Python 3.11 and 3.12.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install "jsonschema==4.21.1"

    log_info "Running botocore unit and functional test suite..."
    pytest tests/unit tests/functional -v
    log_info "botocore test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
