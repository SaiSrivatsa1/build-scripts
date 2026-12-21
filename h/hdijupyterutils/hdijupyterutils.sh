#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : hdijupyterutils
# Version       : 0.22.0
# Source repo   : https://github.com/jupyter-incubator/sparkmagic
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on the given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="hdijupyterutils"
PACKAGE_VERSION="${1:-0.22.0}"
PACKAGE_URL="https://github.com/jupyter-incubator/sparkmagic"
NOARCH="true"
CLONE_DIR="sparkmagic"

RH_DEP_PKGS="git python3-devel python3-pip libgfortran"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv gfortran"
SLES_DEP_PKGS="git python3-devel python3-pip libgfortran"

# =============================================================================
# CALLBACK: custom_test_command
# Install the standalone 'mock' package required by the hdijupyterutils test
# suite (tests import 'from mock import MagicMock' — the separate mock
# distribution is needed even though unittest.mock ships with Python 3).
# Pin ipython<9: hdijupyterutils/ipythondisplay.py does
# 'from IPython.core.display import display, HTML'. IPython 9.0 removed
# 'display' from that submodule entirely; Python 3.11+ resolves ipython>=9
# by default, breaking test collection on all newer runtimes. Capping at <9
# keeps the last-compatible 8.x series for the test environment.
# Scope pytest to hdijupyterutils/ only: running from the sparkmagic monorepo
# root would also collect autovizwidget and sparkmagic tests which require
# additional unrelated dependencies (plotly, requests-kerberos) not needed
# for hdijupyterutils itself.
# =============================================================================
custom_test_command() {
    pip install mock "ipython<9"
    pytest hdijupyterutils/
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"

