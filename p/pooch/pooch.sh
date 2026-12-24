#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pooch
# Version       : v1.4.0
# Source repo   : https://github.com/fatiando/pooch
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Aritrika Ghosh <aritrika@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - pooch is a pure-Python file downloader/cacher library
#   - Published noarch wheel installed via NOARCH, not rebuilt from source
#   - Tests run against the installed PyPI wheel (not the cloned source tree)
#     to avoid _version.py import errors from the raw git checkout
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to v1.4.0, overridable as $1
# =============================================================================
PACKAGE_NAME="pooch"
PACKAGE_VERSION="${1:-v1.4.0}"
PACKAGE_URL="https://github.com/fatiando/pooch"

# =============================================================================
# OPTIONAL: Build configuration
# Pure-Python package; install directly from PyPI
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# No extra system packages needed; the container toolchain is sufficient
# =============================================================================
RH_DEP_PKGS=""

# =============================================================================
# CALLBACK: pre_test
# Install pytest-localftpserver required by test_ftp_downloader fixture
# =============================================================================
pre_test() {
    pip install pytest-localftpserver
}

# =============================================================================
# OPTIONAL: Custom test command
# cd to a neutral directory before running pytest so Python's import system
# does not resolve 'pooch' to the cloned source tree at /workspace/pooch/pooch/
# (which lacks _version.py — generated only during a build by setuptools_scm).
# The installed PyPI wheel ships both _version.py and pooch/tests/__init__.py,
# so --pyargs resolves correctly once the source tree is off sys.path.
# Skip test_check_availability_on_ftp as it relies on external FTP network access.
# =============================================================================
custom_test_command() {
    cd /tmp
    python -m pytest --pyargs pooch.tests -o "addopts=" -k "not test_check_availability_on_ftp"
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
