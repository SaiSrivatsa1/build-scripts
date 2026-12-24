#!/bin/bash -e

# -----------------------------------------------------------------------------
# Package       : distlib
# Version       : 0.4.3
# Source repo   : https://github.com/pypa/distlib
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License 2.0
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - distlib provides low-level utilities for packaging and distributing
#     Python software, including support for metadata, versioning, and
#     installation paths.
#   - The package is a pure Python library; NOARCH=true is used.
#   - custom_test_command() is required (not straight pytest) for two reasons:
#     1. PYTHONPATH=tests is needed: test modules import a local 'compat'
#        module that only exists inside tests/; plain pytest fails with
#        ImportError without it.
#     2. Two tests must be deselected in the container environment:
#        - test_util.py::UtilTestCase::test_package_data: makes an HTTP
#          request to an external URL (red-dove.com) that returns 404.
#        - test_util.py::UtilTestCase::test_sequencer_basic: sensitive to
#          dict ordering; produces a valid but unlisted ordering on
#          Python 3.10/3.12/3.13 (acknowledged upstream).
# -----------------------------------------------------------------------------

# Get the directory containing this script.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="distlib"
PACKAGE_VERSION="${1:-0.4.3}"
PACKAGE_URL="https://github.com/pypa/distlib"

# distlib is a pure Python package.
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# See Notes above for why this is required instead of straight pytest.
# =============================================================================
custom_test_command() {
    PYTHONPATH=tests pytest tests/ \
        --deselect=tests/test_util.py::UtilTestCase::test_package_data \
        --deselect=tests/test_util.py::UtilTestCase::test_sequencer_basic
}

# =============================================================================
# Execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
