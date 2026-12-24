#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : backcall
# Version       : 0.2.0
# Source repo   : https://github.com/takluyver/backcall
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
#   - backcall is a pure Python library providing specifications for callback
#     functions passed in to an API, allowing API authors to define a formal
#     interface for callbacks without coupling to the calling convention.
#   - Pure Python wheel (py2.py3-none-any) — NOARCH=true, installed from PyPI.
#   - No runtime dependencies.
#   - Upstream git tags have no 'v' prefix (e.g., 0.2.0).
#   - Tests: pytest tests/test_callback_prototypes.py → 4 passed on Python 3.10+.
#   - Tracking issue: LOZPY-XXX
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="backcall"
PACKAGE_URL="https://github.com/takluyver/backcall"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 0.2.0)
PACKAGE_VERSION="${1:-0.2.0}"
# Strip leading 'v' if caller passes v0.2.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Runs the upstream pytest suite.
# Expected: 4 passed on Python 3.10+.
# No extra test deps are required — backcall has no runtime dependencies.
# =============================================================================
custom_test_command() {
    log_info "Running backcall test suite..."
    pytest tests/test_callback_prototypes.py -v
    log_info "backcall test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
