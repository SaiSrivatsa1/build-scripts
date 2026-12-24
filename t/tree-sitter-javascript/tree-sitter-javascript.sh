#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tree-sitter-javascript
# Version       : v0.25.0
# Source repo   : https://github.com/tree-sitter/tree-sitter-javascript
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
#   - tree-sitter-javascript provides JavaScript and JSX grammar bindings for
#     the tree-sitter incremental parsing library. Installed directly from
#     PyPI (NOARCH=true); no local compilation required.
#   - Upstream git tags use a 'v' prefix (e.g. v0.25.0); PACKAGE_VERSION must
#     keep the 'v' for git checkout. The template strips it automatically when
#     installing from PyPI (PYPI_VERSION = PACKAGE_VERSION stripped of 'v').
#   - Runtime dependency: tree-sitter (installed by pre_test).
#   - Tests: bindings/python/tests/test_binding.py in the upstream repo
#     contains one pytest test (test_can_load_grammar). The template's
#     standard discovery (*/test_*.py) finds and runs it automatically.
#     No custom_test_command needed.
#     Expected: 1 passed on Python 3.10 through 3.14.
#   - Tracking issue: LOZPY-TODO
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="tree-sitter-javascript"
PACKAGE_VERSION="${1:-v0.25.0}"
PACKAGE_URL="https://github.com/tree-sitter/tree-sitter-javascript"
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_test
# tree-sitter is the only runtime dependency required by the test suite.
# pytest itself is already installed by the template before this hook runs.
# =============================================================================
pre_test() {
    pip install "tree-sitter>=0.23.0"
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
