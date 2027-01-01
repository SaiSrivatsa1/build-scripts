#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : jeepney
# Version       : 0.9.0
# Source repo   : https://gitlab.com/takluyver/jeepney
# Tested on     : RHEL:9.8 (s390x); Python 3.10-3.14
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Installs the assigned NOARCH release and its upstream test dependencies.
#   - Requires D-Bus and runs pytest inside a private dbus-run-session.
#   - Upstream tag 0.9 corresponds to PyPI release 0.9.0.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="jeepney"
PACKAGE_VERSION="${1:-0.9.0}"
PACKAGE_URL="https://gitlab.com/takluyver/jeepney"
PYPI_NAME="jeepney"
PYPI_VERSION="${PACKAGE_VERSION#v}"
# Upstream tag 0.9 corresponds to PyPI release 0.9.0.
if [[ "${PYPI_VERSION}" == "0.9" || "${PYPI_VERSION}" == "0.9.0" ]]; then
    PACKAGE_VERSION="0.9"
    PYPI_VERSION="0.9.0"
fi

NOARCH="true"
RH_DEP_PKGS="dbus-daemon"
DEB_DEP_PKGS="dbus-daemon"
SLES_DEP_PKGS="dbus-1"

pre_test() {
    python -m pip install "${PYPI_NAME}[test]==${PYPI_VERSION}"
}

# Upstream integration CI exercises D-Bus inside a private session bus.
custom_test_command() {
    dbus-run-session -- python -m pytest --import-mode=importlib -o "addopts="
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
