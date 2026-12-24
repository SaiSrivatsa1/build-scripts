#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : multipledispatch
# Version       : 0.6.0
# Source repo   : https://github.com/mrocklin/multipledispatch
# Tested on     : UBI:9.3
# Language      : Python
# Script License: BSD License
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - multipledispatch provides multiple dispatch functionality in Python.
#   - The package allows function dispatch based on argument types.
#   - The package is pure Python and architecture-independent.
#   - pytest-benchmark is required as a test dependency because the
#     test suite uses the benchmark fixture.
#   - The default pytest run from the common template is used for testing.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="multipledispatch"
PACKAGE_VERSION="${1:-0.6.0}"
PACKAGE_URL="https://github.com/mrocklin/multipledispatch"

# Pure Python package available from PyPI
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_test
# pytest-benchmark is required because the test suite uses the benchmark fixture.
# =============================================================================
pre_test() {
    pip install pytest-benchmark
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
