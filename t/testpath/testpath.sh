#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : testpath
# Version       : 0.6.0
# Source repo   : https://github.com/jupyter/testpath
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
#   - testpath is a pure Python library providing utilities for testing code
#     that works with files and commands.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - No runtime dependencies.
#   - Upstream git tags have no 'v' prefix (e.g., 0.6.0).
#   - Tests: pytest → 14 passed on Python 3.11 and 3.12.
#     Tests live at tests/test_*.py — matched by the template default glob.
#     No extra test dependencies beyond pytest (installed by template).
#   - Tracking issue: LOZPY-367
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="testpath"
PACKAGE_URL="https://github.com/jupyter/testpath"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 0.6.0)
PACKAGE_VERSION="${1:-0.6.0}"
# Strip leading 'v' if caller passes v0.6.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
