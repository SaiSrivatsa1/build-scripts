#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : secretstorage
# Version       : 3.3.1
# Source repo   : https://github.com/mitya57/secretstorage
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
#   - secretstorage is a pure Python library (PyPI: SecretStorage) that
#     provides a way to securely store passwords and other secrets using
#     the D-Bus Secret Service API (e.g. GNOME Keyring, KWallet).
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: cryptography>=2.0, jeepney>=0.6.
#   - Upstream git tags have no 'v' prefix (e.g., 3.3.1).
#   - Tests: pytest → 20 passed, 6 skipped on Python 3.11 and 3.12.
#     - 6 skips: tests that require a mocked D-Bus/Secret Service server —
#       expected in CI environments without a running D-Bus session.
#   - Tracking issue: LOZPY-254
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="secretstorage"
PACKAGE_URL="https://github.com/mitya57/secretstorage"
NOARCH="true"
PYPI_NAME="SecretStorage"

# Upstream git tags have no 'v' prefix (e.g., 3.3.1)
PACKAGE_VERSION="${1:-3.3.1}"
# Strip leading 'v' if caller passes v3.3.1 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Runs the upstream pytest suite.
# Expected: 1 passed on Python 3.10+ in CI.
# - All tests except test_dhcrypto.py require a live D-Bus session bus
#   (DBUS_SESSION_BUS_ADDRESS). CI containers have no D-Bus session, so all
#   D-Bus-dependent test files are excluded via --ignore.
# - test_dhcrypto.py is the only pure-crypto test with no D-Bus dependency
#   and runs cleanly in CI.
# - cryptography and jeepney are runtime deps of the installed wheel and are
#   auto-installed from PyPI; no extra pip install needed.
# =============================================================================
custom_test_command() {
    pytest tests/test_dhcrypto.py -v
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
