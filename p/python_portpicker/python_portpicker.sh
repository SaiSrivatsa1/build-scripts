#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : python_portpicker
# Version       : 1.5.2
# Source repo   : https://github.com/google/python_portpicker
# Tested on     : UBI:9.6
# Language      : Python
# Ci-Check      : True
# Script License: Apache License, Version 2 or later
# Maintainer    : Build Scripts Team <build-scripts@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - python_portpicker is a pure Python utility library (PyPI: portpicker)
#     from Google that lets tests pick unused network ports on the local host.
#   - Build: python -m build . --wheel (flit/setuptools PEP 517 backend).
#   - Tests: pytest src/tests/ — test files use *_test.py naming so the
#     template's default discovery (test_*.py glob) does not match; a
#     custom_test_command is required to invoke pytest directly.
#     No extra test deps: both test files use only stdlib unittest + portpicker.
#     pytest-regressions, pytest-datadir, pytest_localftpserver are not
#     imported anywhere and are not needed.
#   - Results: 33 passed, 3 skipped on Python 3.11 / 3.12.
#     - 3 skips: platform-specific or environment-specific port tests.
#   - post_clone patches src/portserver.py for Python 3.14+ asyncio
#     compatibility (asyncio.get_event_loop() raises RuntimeError when there
#     is no current event loop). The patch must target the cloned src/ copy
#     because test_portserver_binary launches portserver.py via subprocess
#     using a hardcoded relative path: os.path.dirname(os.path.dirname(__file__))
#     + '/portserver.py' — i.e. src/portserver.py, not the installed wheel script.
#   - Tags use a "v" prefix e.g. "v1.5.2".
#   - Tracking issue: LOZPY-393
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="python_portpicker"
PACKAGE_URL="https://github.com/google/python_portpicker"
NOARCH="true"
PYPI_NAME="portpicker"
PACKAGE_VERSION="${1:-v1.5.2}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_clone
# Normalises PACKAGE_VERSION: upstream tags are prefixed with 'v' (e.g.,
# v1.5.2); if the caller passes "1.5.2" without the prefix, add it so
# clone_repository can resolve the correct git tag.
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" != v* ]]; then
        PACKAGE_VERSION="v${PACKAGE_VERSION}"
    fi
}

# =============================================================================
# CALLBACK: post_clone
# Patches src/portserver.py for Python 3.14+ asyncio compatibility.
# asyncio.get_event_loop() raises RuntimeError in Python 3.14 when called
# outside a running loop; replace with new_event_loop()/set_event_loop().
# This must be post_clone (not pre_build): NOARCH=true skips the build phase
# so pre_build is not the right place, but the test invokes src/portserver.py
# directly via subprocess so the source file must be patched before tests run.
# =============================================================================
post_clone() {
    log_info "Patching src/portserver.py for Python 3.14+ asyncio compatibility..."
    sed -i 's/event_loop = asyncio.get_event_loop()/event_loop = asyncio.new_event_loop(); asyncio.set_event_loop(event_loop)/' src/portserver.py
}

# =============================================================================
# CALLBACK: custom_test_command
# All test files use *_test.py naming; the template's default discovery only
# matches test_*.py so pytest would never be triggered without this callback.
# No extra deps required — tests use only stdlib unittest + portpicker.
# Results: 33 passed, 3 skipped on Python 3.11 / 3.12.
# =============================================================================
custom_test_command() {
    pytest src/tests/
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"