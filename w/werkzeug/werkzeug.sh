#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : werkzeug
# Version       : 3.1.3
# Source repo   : https://github.com/pallets/werkzeug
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
#   - Werkzeug is a comprehensive WSGI web application library. Pure Python
#     wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags have no 'v' prefix (e.g. 3.1.3). Strip 'v' if passed.
#   - Runtime dependency: MarkupSafe>=2.1.1.
#   - Tests: tests/ — 947 passed, 1 skipped on Python 3.12.
#     Test deps: cryptography, ephemeral-port-reserve, pytest-timeout, watchdog
#     — installed by pre_test(). pytest itself is installed by the template.
#   - pytest is pinned to <9: filterwarnings=error in pyproject.toml promotes
#     pytest 9.x deprecation warnings to errors. pytest 8.x avoids this.
#   - cryptography is installed without a pinned version so pip resolves a
#     pre-built wheel. The pinned cryptography==43.0.3 in requirements/tests.txt
#     builds from source and requires Rust which is not present in CI.
#   - custom_test_command runs pytest directly, bypassing tox (which would
#     install requirements/tests.txt and trigger the Rust build failure).
#   - Tracking issue: LOZPY-274
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="werkzeug"
PACKAGE_VERSION="${1:-3.1.3}"
PACKAGE_URL="https://github.com/pallets/werkzeug"
NOARCH="true"

# Upstream tags have no 'v' prefix; strip if caller passes v3.1.3 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Run pytest directly to bypass tox. tox reads requirements/tests.txt which
# pins cryptography==43.0.3 — that version builds from source and requires
# Rust. Running pytest directly uses the pre-built cryptography wheel
# installed by pre_test() instead.
# =============================================================================
custom_test_command() {
    pip install "pytest<9" cryptography ephemeral-port-reserve pytest-timeout watchdog
    python -m pytest tests/ -v
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
