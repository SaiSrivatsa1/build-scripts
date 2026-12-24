#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : cloudpickle
# Version       : v3.1.1
# Source repo   : https://github.com/cloudpipe/cloudpickle
# Tested on     : UBI:9.6
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to v3.1.1, overridable as $1
# =============================================================================
PACKAGE_NAME="cloudpickle"
PACKAGE_VERSION="${1:-v3.1.1}"
PACKAGE_URL="https://github.com/cloudpipe/cloudpickle"
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building cloudpickle
# =============================================================================
# cloudpickle is pure Python — only needs git + pip tooling
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_test
# Installs test prerequisites before the test phase
# =============================================================================
pre_test() {
    pip install psutil
}

# =============================================================================
# CALLBACK: custom_test_command
# tox tries to rebuild from sdist using flit_core which fails on Python <3.x
# environments. The package is already installed from PyPI (NOARCH=true).
# =============================================================================
custom_test_command() {
    python -m pytest tests/ -x -q
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
