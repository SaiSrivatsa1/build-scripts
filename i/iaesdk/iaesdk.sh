#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : iaesdk
# Version       : 3.3.0
# Source repo   : https://github.com/IBM/ibm-iae-python-sdk
# Tested on     : RHEL:9.8 (s390x); Python 3.10-3.14
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Installs the assigned source-only IBM Analytics Engine SDK release from PyPI.
#   - Verifies the original release commit before using a public mirror fallback.
#   - Runs upstream tests with responses; external-service skips remain upstream-defined.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="iaesdk"
PACKAGE_VERSION="${1:-v3.3.0}"
PACKAGE_URL="https://github.com/IBM/ibm-iae-python-sdk"
PYPI_NAME="iaesdk"
PYPI_VERSION="${PACKAGE_VERSION#v}"
PACKAGE_VERSION="v${PYPI_VERSION}"

NOARCH="true"
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# The original IBM repository no longer serves this release publicly. Fetch
# only the commit recorded for v3.3.0, including its original upstream tests.
IAESDK_330_COMMIT=364fb0479bedcc393e6793a3fa749d1b715de62b
pre_clone() {
    [[ "$PACKAGE_VERSION" == v3.3.0 ]] || return 0
    if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then return 0; fi
    mkdir -p "$CLONE_DIR" && cd "$CLONE_DIR" && git init -q || return 1
    if ! GIT_TERMINAL_PROMPT=0 git fetch --no-tags --depth=1 "$PACKAGE_URL" "$IAESDK_330_COMMIT"; then
        git fetch --no-tags --depth=1 https://github.com/josiah-ju/ibm-iae-python-sdk.git "$IAESDK_330_COMMIT" || return 1
    fi
    [[ "$(git rev-parse FETCH_HEAD)" == "$IAESDK_330_COMMIT" ]] || return 1
    git checkout -q --detach "$IAESDK_330_COMMIT" && git tag v3.3.0
}

post_clone() {
    [[ "$PACKAGE_VERSION" != v3.3.0 || "$(git rev-parse HEAD)" == "$IAESDK_330_COMMIT" ]]
}

# The source-only release imports pkg_resources during packaging.
SETUPTOOLS_VERSION="==80.9.0"
pre_test() {
    python -m pip install 'setuptools==80.9.0' 'wheel==0.45.1' 'responses>=0.23.3,<1' || return 1
    python -m pip install --no-build-isolation "${PYPI_NAME}==${PYPI_VERSION}"
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
