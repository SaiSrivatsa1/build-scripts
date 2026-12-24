#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : poetry-core
# Version       : 2.3.0
# Source repo   : https://github.com/python-poetry/poetry-core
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
#   - poetry-core is a lightweight PEP 517-compliant build backend extracted
#     from the main Poetry tool. It enables pip to build Poetry-managed
#     projects (wheels/SDists) without requiring the full Poetry application.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags have no 'v' prefix (e.g., 2.3.0).
#   - Tests: pytest tests/ → 2805 passed, 5 skipped, 9 deselected on Python 3.11.
#   - Test dependencies are declared under [tool.poetry.group.test.dependencies]:
#     pytest-cov, pytest-mock, build, setuptools, tomli-w, virtualenv,
#     trove-classifiers; installed in custom_test_command().
#   - Tracking issue: LOZPY-545
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="poetry-core"
PACKAGE_URL="https://github.com/python-poetry/poetry-core"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 2.3.0)
PACKAGE_VERSION="${1:-2.3.0}"
# Strip leading 'v' if caller passes v2.3.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Install test group dependencies declared in pyproject.toml and run pytest.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies for poetry-core..."
    pip install pytest-cov pytest-mock build setuptools tomli-w virtualenv \
        trove-classifiers
    log_info "Running poetry-core test suite..."
    pytest tests/ -v
    log_info "poetry-core test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
