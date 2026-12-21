#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : alembic
# Version       : 1.13.3
# Source repo   : https://github.com/sqlalchemy/alembic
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
#   - alembic is a database migrations tool written by the author of SQLAlchemy.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags use a 'rel_' prefix with underscores (e.g., rel_1_13_3).
#   - Tests: pytest tests/ → 1519 passed, 452 skipped on Python 3.10+.
#     - Runtime dependencies: SQLAlchemy>=1.3.0, Mako, typing-extensions>=4.
#     - Pre-test pins sqlalchemy<2.0.36 for compatibility with 1.13.3 test suite.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="alembic"
PACKAGE_URL="https://github.com/sqlalchemy/alembic"
NOARCH="true"

# Upstream git tags use 'rel_X_Y_Z' format (e.g., rel_1_13_3)
PACKAGE_VERSION="${1:-1.13.3}"
# Clean PyPI version (strip 'v' and 'rel_' if present)
CLEAN_VER="${PACKAGE_VERSION#rel_}"
CLEAN_VER="${CLEAN_VER#v}"
CLEAN_VER="${CLEAN_VER//_/.}"
PYPI_VERSION="${CLEAN_VER}"

# =============================================================================
# CALLBACK: pre_clone
# Adjusts PACKAGE_VERSION to upstream git tag format (rel_X_Y_Z) before git clone
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" != rel_* ]]; then
        TAG_VER="${CLEAN_VER//./_}"
        PACKAGE_VERSION="rel_${TAG_VER}"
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
# Installs test dependencies and runs the upstream pytest test suite.
# Expected: ~1519 passed, ~452 skipped on Python 3.10+.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install "sqlalchemy<2.0.36" Mako pytest

    log_info "Running alembic test suite..."
    pytest tests/ -v
    log_info "alembic test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
