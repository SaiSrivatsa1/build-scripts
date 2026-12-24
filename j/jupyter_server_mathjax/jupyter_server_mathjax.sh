#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : jupyter_server_mathjax
# Version       : 0.2.6
# Source repo   : https://github.com/jupyter-server/jupyter_server_mathjax
# Tested on     : UBI:9.6
# Language      : Python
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
#   - jupyter_server_mathjax requires nodejs/npm to fetch MathJax static
#     assets into jupyter_server_mathjax/static before packaging/testing.
#   - Tags are bare numbers e.g. "0.2.6" — NOT "v0.2.6".
#   - Build backend: setuptools.build_meta with jupyter_packaging.
#   - Test deps: pytest, pytest-asyncio, anyio, jupyter-server>=1.1,<2,
#     pytest-console-scripts, pytest-timeout, pytest-tornasync.
#     jupyter-server is pinned to <2 because v2+ removed the built-in
#     pytest_plugin module; conftest.py references jupyter_server.pytest_plugin.
#   - Tracking issue: LOZPY-410
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="jupyter_server_mathjax"
PACKAGE_VERSION="${1:-0.2.6}"
PACKAGE_URL="https://github.com/jupyter-server/jupyter_server_mathjax"
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip nodejs npm"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv nodejs npm"
SLES_DEP_PKGS="git python3-devel python3-pip nodejs npm"

# =============================================================================
# CALLBACK: pre_build
# Installs the build backend and builds static MathJax assets using npm.
# =============================================================================
pre_build() {
    log_info "Installing build backend and build dependencies..."
    pip install "setuptools>=60,<80" wheel build "jupyter_packaging>=0.10,<2"

    log_info "Building MathJax static assets..."
    npm install
    npm run build
}

# =============================================================================
# CALLBACK: pre_test
# Installs extra test dependencies before the default pytest run.
# =============================================================================
pre_test() {
    log_info "Installing test dependencies..."
    pip install pytest-asyncio anyio "jupyter-server>=1.1,<2" \
        pytest-console-scripts pytest-timeout pytest-tornasync
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"