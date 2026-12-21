#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : cython
# Version       : 3.0.12
# Source repo   : https://github.com/cython/cython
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
# PACKAGE_VERSION defaults to 3.0.12, overridable as $1
# =============================================================================
PACKAGE_NAME="cython"
PACKAGE_VERSION="${1:-3.0.12}"
PACKAGE_URL="https://github.com/cython/cython"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building cython
# =============================================================================
RH_DEP_PKGS="gcc gcc-c++ git make python3-devel python3-pip"
DEB_DEP_PKGS="gcc g++ git make python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="gcc gcc-c++ git make python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Run the Cython test suite for the detected Python version
# =============================================================================
custom_test_command() (
    # System Python 3.11's --as-needed can drop the C++ exception runtime
    # required by generated extensions (undefined __gxx_personality_v0).
    if python -c 'import sys; sys.exit(not (sys.platform.startswith("linux") and sys.version_info[:2] == (3, 11)))'; then
        export LDFLAGS="${LDFLAGS:+${LDFLAGS} }-Wl,--no-as-needed"
    fi
    python runtests.py -vv -j 4
)

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
