#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : async_generator
# Version       : v1.10
# Source repo   : https://github.com/python-trio/async_generator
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
#   - async_generator provides async generators and context managers for
#     Python 3.5+, back-porting the yield-in-async-def syntax.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - No runtime dependencies.
#   - Upstream git tags use a 'v' prefix (e.g., v1.10).
#   - Tests: pytest → 43 passed, 48 warnings on Python 3.12.
#     DeprecationWarnings are expected: upstream uses the deprecated
#     (type, exc, tb) signature of throw()/athrow() which Python 3.12+
#     warns about. These do not affect test outcomes.
#   - Tracking issue: LOZPY-141
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="async_generator"
PACKAGE_URL="https://github.com/python-trio/async_generator"
NOARCH="true"

# Upstream git tags use a 'v' prefix (e.g., v1.10)
PACKAGE_VERSION="${1:-v1.10}"
pre_clone(){
if [[ "${PACKAGE_VERSION}" != v* ]]; then
    PACKAGE_VERSION="v${PACKAGE_VERSION}"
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
# Runs the upstream pytest suite.
# Expected: 43 passed, 48 warnings on Python 3.10+.
# DeprecationWarnings from the (type, exc, tb) throw()/athrow() signature are
# expected and do not indicate test failures.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install pytest

    log_info "Running async_generator test suite..."
    pytest async_generator/_tests/ -v
    log_info "async_generator test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
