# Package       : aiohappyeyeballs
# Version       : v2.6.1
# Source repo   : https://github.com/aio-libs/aiohappyeyeballs
# Tested on     : UBI:9.7
# Language      : Python
# Travis-Check  : True
# Script License: Apache License, Version 2 or later
# Maintainer    : Vansh <vansh@ibm.com>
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
# PACKAGE_VERSION defaults to v2.6.1, overridable as $1
# =============================================================================
PACKAGE_NAME="aiohappyeyeballs"
PACKAGE_VERSION="${1:-v2.6.1}"
PACKAGE_URL="https://github.com/aio-libs/aiohappyeyeballs"

NOARCH="true"
PYPI_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building aiohappyeyeballs
# =============================================================================
RH_DEP_PKGS="git sqlite sqlite-devel python3 python3-pip python3-devel"
DEB_DEP_PKGS="git gcc g++ make libsqlite3-dev python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make sqlite3-devel python3-devel python3-pip"



# =============================================================================
# CALLBACK: pre_test
# Install pinned pytest-asyncio before the test phase
# =============================================================================
pre_test() {
    pip install "pytest-asyncio<1.0.0"
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"

