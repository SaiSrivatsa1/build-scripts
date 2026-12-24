#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : websocket-client
# Version       : v1.8.0
# Source repo   : https://github.com/websocket-client/websocket-client.git
# Tested on     : UBI:9.6
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Sai-Sindhuri-Avulamanda <Sai.Sindhuri.Avulamanda@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - NOARCH=true: no local build; template installs the PyPI wheel into .venv-test
#   - PYPI_VERSION strips the leading 'v' from the Git ref for PyPI lookup
#   - Pure-Python library from websocket-client, no compiled extension
#   - Published noarch wheel installed via NOARCH, not rebuilt
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="websocket-client"
PACKAGE_VERSION="${1:-v1.8.0}"
PACKAGE_URL="https://github.com/websocket-client/websocket-client.git"

# OPTIONAL: Build configuration
# NOARCH: upstream publishes noarch wheels; install from PyPI, skip local build
NOARCH="true"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# OPTIONAL: Build configuration
# PyPI version omits the leading 'v' present in the Git ref
PYPI_VERSION="${PACKAGE_VERSION#v}"

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    pytest websocket/tests -v -r f
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
