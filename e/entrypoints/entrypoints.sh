#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : entrypoints
# Version       : 0.4
# Source repo   : https://github.com/takluyver/entrypoints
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
#   - entrypoints is a pure-Python library
#   - Published noarch wheel installed via NOARCH, not rebuilt from source
#   - No compiled extensions; no extra system packages needed
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to 0.4, overridable as $1
# =============================================================================
PACKAGE_NAME="entrypoints"
PACKAGE_VERSION="${1:-0.4}"
PACKAGE_URL="https://github.com/takluyver/entrypoints"

# =============================================================================
# OPTIONAL: Build configuration
# entrypoints is a pure-Python package; install directly from PyPI
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# entrypoints has no extra system package dependencies; the container toolchain is sufficient
# =============================================================================
RH_DEP_PKGS=""

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
