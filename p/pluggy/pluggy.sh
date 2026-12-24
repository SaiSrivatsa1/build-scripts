#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pluggy
# Version       : 1.5.0
# Source repo   : https://github.com/pytest-dev/pluggy
# Tested on     : UBI:9.6
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Aritrika ghosh <aritrika@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="pluggy"
PACKAGE_VERSION="${1:-1.5.0}"
PACKAGE_URL="https://github.com/pytest-dev/pluggy"
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# pluggy is pure Python — no C extensions, no native libraries needed
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# Custom test command
# pluggy uses pytest; clear addopts to avoid stale config from setup.cfg
# =============================================================================

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
