#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : importlib_metadata
# Version       : 8.6.1
# Source repo   : https://github.com/python/importlib_metadata
# Tested on     : RHEL:9.8 (s390x); Python 3.10-3.14
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Installs the assigned NOARCH release with its upstream test dependencies.
#   - Pins the performance-test reference to upstream 8.6.0.
#   - Provides matching CPython test.support fixtures when the interpreter omits them.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="importlib_metadata"
PACKAGE_VERSION="${1:-v8.6.1}"
PACKAGE_URL="https://github.com/python/importlib_metadata"
PYPI_NAME="importlib_metadata"
PYPI_VERSION="${PACKAGE_VERSION#v}"
PACKAGE_VERSION="v${PYPI_VERSION}"

NOARCH="true"
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

pre_test() {
    # Compare the five upstream benchmarks against v8.6.0. Upstream HEAD
    # now requires Python 3.11, so it cannot serve as a 3.10 control.
    git apply "${SCRIPT_DIR}/benchmark-control.patch" || return 1
    # 1.7 queries stdlib distribution discovery while upstream's conftest resets it.
    python -m pip install 'pluggy==1.6.0' 'pytest-perf==1.0.0' "${PYPI_NAME}[test]==${PYPI_VERSION}" || return 1
    if ! python -c 'from test.support import os_helper, import_helper' 2>/dev/null; then
        # The minimal Python RPM omits test.support. Use the same CPython release.
        local version support_dir archive
        version=$(python -c 'import platform; print(platform.python_version())') || return 1
        support_dir=$(mktemp -d) || return 1
        archive="${support_dir}/cpython.tar.gz"
        curl --fail --location --retry 2 --output "${archive}" \
            "https://www.python.org/ftp/python/${version}/Python-${version}.tgz" || return 1
        tar -xzf "${archive}" -C "${support_dir}" "Python-${version}/Lib/test" || return 1
        export PYTHONPATH="${support_dir}/Python-${version}/Lib${PYTHONPATH:+:${PYTHONPATH}}"
        python -c 'from test.support import os_helper, import_helper' || return 1
    fi
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
