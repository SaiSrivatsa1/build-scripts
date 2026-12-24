#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : colorama
# Version       : 0.4.6
# Source repo   : https://github.com/tartley/colorama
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
# PACKAGE_VERSION defaults to 0.4.6, overridable as $1
# =============================================================================
PACKAGE_NAME="colorama"
PACKAGE_VERSION="${1:-0.4.6}"
PACKAGE_URL="https://github.com/tartley/colorama"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
# Pure Python — install from PyPI; no architecture-specific wheel needed
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building colorama
# =============================================================================
# colorama is pure Python — only needs git + pip tooling
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
