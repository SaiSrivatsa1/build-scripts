#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : jupyter-core
# Version       : v5.7.2
# Source repo   : https://github.com/jupyter/jupyter_core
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
#   - jupyter_core provides base application classes and configuration
#     inherited by all other Jupyter projects. Pure Python — no C extensions.
#   - The upstream repo is named "jupyter_core" (underscore); CLONE_DIR is
#     set accordingly so clone_repository places the checkout in jupyter_core/.
#   - Tags use a "v" prefix e.g. "v5.7.2".
#   - Build: python -m build . --wheel (standard PEP 517 wheel).
#   - Tests: pytest — all test files use test_*.py naming, template default
#     discovery applies. addopts in pyproject.toml contains --doctest-modules
#     and --strict-markers which are cleared by the template (-o "addopts=").
#     platformdirs and traitlets are install_requires of jupyter_core and are
#     auto-installed with the package. pytest-xdist is not used by the tests.
#     No extra test deps needed.
#   - Results: 73 passed, 14 skipped on Python 3.12.
#     Skips are macOS/Windows-only path tests; expected on Linux.
#   - Tracking issue: LOZPY-139
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="jupyter-core"
PACKAGE_VERSION="${1:-v5.7.2}"
PACKAGE_URL="https://github.com/jupyter/jupyter_core"
NOARCH="true"

# The upstream repo is named "jupyter_core" (underscore).
CLONE_DIR="jupyter_core"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"