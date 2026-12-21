#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : wrapt
# Version       : 1.17.2
# Source repo   : https://github.com/GrahamDumpleton/wrapt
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
#   - wrapt is a Python module for decorators, wrappers, and monkey patching
#     (PyPI: wrapt). It includes an optional C extension for performance-
#     critical code paths; the pure Python fallback is also available.
#   - Built from source (C extension) — NOARCH is not set.
#   - Upstream git tags have no 'v' prefix (e.g., 1.17.2).
#   - Tests: pytest tests/ → all passed on Python 3.10+.
#   - Tracking issue: LOZPY-TBD
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="wrapt"
PACKAGE_URL="https://github.com/GrahamDumpleton/wrapt"

# Upstream git tags have no 'v' prefix (e.g., 1.17.2)
PACKAGE_VERSION="${1:-1.17.2}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip gcc"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv gcc"
SLES_DEP_PKGS="git python3 python3-devel python3-pip gcc"

# =============================================================================
# CALLBACK: pre_clone
# Strip any accidental leading 'v' before clone — upstream tags have no
# 'v' prefix (e.g., 1.17.2), so git checkout must use the bare version.
# =============================================================================
pre_clone() {
    PACKAGE_VERSION="${PACKAGE_VERSION#v}"
}

# =============================================================================
# CALLBACK: custom_test_command
# Runs the upstream pytest suite.
# pytest is pinned to <9: wrapt's tests/conftest.py implements the
# pytest_pycollect_makemodule hook with a legacy 'path' argument that was
# removed in pytest 9.x, causing a PluginValidationError at collection time.
# pytest 8.x retains the old signature and runs cleanly.
# Expected: all passed on Python 3.10+.
# =============================================================================
custom_test_command() {
    pip install "pytest<9"
    python -m pytest tests/ -v
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
