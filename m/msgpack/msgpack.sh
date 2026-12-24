#!/bin/bash -e

# -----------------------------------------------------------------------------
# Package       : msgpack
# Version       : v0.6.1
# Source repo   : https://github.com/msgpack/msgpack-python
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
#   - msgpack is a MessagePack serializer implementation for Python.
#   - The package is available on PyPI as "msgpack".
#   - NOARCH=true is being used for this build validation.
#   - The default Python build and test commands from the common template
#     are used initially.
# -----------------------------------------------------------------------------

# Get the directory containing this script.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# -----------------------------------------------------------------------------
# Package metadata
# -----------------------------------------------------------------------------

PACKAGE_NAME="msgpack"
PACKAGE_VERSION="${1:-v0.6.1}"
PACKAGE_URL="https://github.com/msgpack/msgpack-python"

# Try msgpack as a noarch package.
NOARCH="true"

# -----------------------------------------------------------------------------
# System dependencies
# -----------------------------------------------------------------------------

RH_DEP_PKGS="git python3-devel python3-pip gcc gcc-c++"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv build-essential"
SLES_DEP_PKGS="git python3-devel python3-pip gcc gcc-c++"

# -----------------------------------------------------------------------------
# Source the common Python build/test template.
# -----------------------------------------------------------------------------

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
