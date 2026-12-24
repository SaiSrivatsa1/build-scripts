#!/bin/bash -e

# -----------------------------------------------------------------------------
# Package       : mako
# Version       : rel_1_3_9
# Source repo   : https://github.com/sqlalchemy/mako
# Tested on     : UBI:9.3
# Language      : Python
# Script License: MIT License
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on the given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - Mako is a template library written in Python.
#   - The upstream Git tag is rel_1_3_9.
#   - The corresponding PyPI release is 1.3.9.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="mako"
PACKAGE_VERSION="${1:-rel_1_3_9}"
PACKAGE_URL="https://github.com/sqlalchemy/mako"

NOARCH="true"

# Git tag differs from the PyPI version.
PYPI_VERSION="1.3.9"

RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

pre_test() {
    log_info "Installing Mako test dependencies..."

    pip install --upgrade \
        "pytest<9" \
        "Pygments<2.19" \
        pytest-asyncio \
        pytest-xdist \
        pytest-cov \
        hypothesis \
        Babel \
        Beaker \
        dogpile.cache \
        lingua
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
