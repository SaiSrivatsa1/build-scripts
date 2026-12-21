#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : attrs
# Version       : 25.3.0
# Source repo   : https://github.com/python-attrs/attrs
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
#   - attrs is a pure Python library that simplifies class definitions with
#     automatic generation of dunder methods, validation, and conversion.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - No runtime dependencies.
#   - Upstream git tags have no 'v' prefix (e.g., 25.3.0).
#   - Tests: pytest → 1338 passed, 8 skipped, 1 xfailed on Python 3.12.
#     Skips are expected:
#       - test_3rd_party.py: cloudpickle not installed (optional dep).
#       - test_functional.py: 3 tests require Python 3.13+.
#       - test_make.py: 1 test is pre-3.10 only.
#       - test_pyright.py: 2 tests require pyright (not installed in CI).
#       - test_slots.py: 1 test is PyPy-only.
#   - Tracking issue: LOZPY-9
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="attrs"
PACKAGE_URL="https://github.com/python-attrs/attrs"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 25.3.0)
PACKAGE_VERSION="${1:-25.3.0}"
# Strip leading 'v' if caller passes v25.3.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs test dependencies and runs the upstream pytest suite.
# Expected: 1338 passed, 8 skipped, 1 xfailed on Python 3.10+.
# Skips for cloudpickle, pyright, PyPy, and Python 3.13+ features are expected.
# cloudpickle is optional and omitted — its absence causes 1 expected skip.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install "pytest>=4.3.0" pytest-xdist hypothesis pympler

    log_info "Running attrs test suite..."
    pytest tests/ -v
    log_info "attrs test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
