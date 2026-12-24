#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : ipython
# Version       : 7.34.0
# Source repo   : https://github.com/ipython/ipython
# Tested on     : UBI:9.6
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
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
# PACKAGE_VERSION defaults to 7.34.0, overridable as $1
# =============================================================================
PACKAGE_NAME="ipython"
PACKAGE_VERSION="${1:-7.34.0}"
PACKAGE_URL="https://github.com/ipython/ipython"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building ipython
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PYPI_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# CALLBACK: pre_test
# Installs test prerequisites before the test phase
# =============================================================================
pre_test() {
    # New matplotlib-inline releases require APIs absent from IPython 7.
    python -m pip install 'matplotlib-inline<0.2'
}

# =============================================================================
# CALLBACK: custom_test_command
# Replaces the template's default test command
# =============================================================================
custom_test_command() {
    # Functional smoke test: the upstream suite uses legacy nose.
    (cd /tmp && python - <<'PY_SMOKE'
"""Functional checks against the installed IPython release."""
from IPython.core.interactiveshell import InteractiveShell

shell = InteractiveShell.instance()
result = shell.run_cell("answer = sum(range(7))\nanswer", store_history=False)
assert result.success and result.result == 21, result
assert shell.user_ns["answer"] == 21
assert shell.object_inspect("answer")["found"]
print("IPython execution and inspection passed")
PY_SMOKE
    )
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
