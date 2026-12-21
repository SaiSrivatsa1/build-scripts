#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : debugpy
# Version       : v1.8.13
# Source repo   : https://github.com/Microsoft/debugpy
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - debugpy is a Python debugger developed by Microsoft implementing the
#     Debug Adapter Protocol (DAP).
#   - Installed from PyPI via pip.
#   - tests/requirements.txt is installed before pytest so that pytest_timeout
#     and other test dependencies are available, producing a full pass/fail count.
#   - attach_pid tests are deselected: ptrace/PTRACE_ATTACH is blocked in
#     containers and all such tests crash the xdist workers.
#   - test_django.py and test_flask.py are deselected: pytest>=9.0 no longer
#     allows marks to be applied to fixtures (incompatible test code).
#   - On Python 3.14, debugpy v1.8.13 does not fully support the new
#     interpreter internals; all debug-session tests (launch/attach) crash
#     xdist workers. Tests are restricted to the non-session unit tests via
#     -k "not (launch or attach)" on 3.14.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="debugpy"
PACKAGE_VERSION="${1:-v1.8.13}"
PACKAGE_URL="https://github.com/Microsoft/debugpy"

NOARCH="true"

RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

custom_test_command() {
    cd /workspace/debugpy
    pip install -r tests/requirements.txt

    PYMINOR="${PYTHON_VERSION##*.}"
    if [ "${PYMINOR}" -ge 14 ]; then
        # debugpy v1.8.13 does not fully support Python 3.14 internals;
        # all debug-session tests (launch/attach) crash xdist workers.
        # Restrict to non-session unit tests only.
        K_FILTER="not (launch or attach)"
    else
        K_FILTER="not attach_pid"
    fi

    pytest tests \
        --ignore=tests/debugpy/test_django.py \
        --ignore=tests/debugpy/test_flask.py \
        -k "${K_FILTER}" \
        > test_logs.txt
    cat test_logs.txt
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
