#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : munch
# Version       : 4.0.0
# Source repo   : https://github.com/Infinidat/munch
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
#   - munch is a dictionary that supports attribute-style access
#     (a la JavaScript objects), extending Python's built-in dict.
#   - Pure Python wheel (py2.py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags have no 'v' prefix (e.g., 4.0.0).
#   - Tests: pytest → 110 passed on Python 3.11 and 3.12.
#     setup.cfg configures testpaths=tests; tests include test_yaml.py which
#     requires PyYAML — installed via custom_test_command().
#   - Fix: test_reserved_attributes is parametrized over dir(Munch). Python 3.13
#     added two new non-callable class attributes — __firstlineno__ (int) and
#     __static_attributes__ (tuple) — that are not handled in the test's known
#     list, causing the catch-all assert callable(attr) to fail. These two cases
#     are deselected on Python 3.13+ via custom_test_command().
#     Expected: 110 passed on Python 3.13+ (112 collected, 2 deselected).
#   - Tracking issue: LOZPY-307
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="munch"
PACKAGE_URL="https://github.com/Infinidat/munch"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 4.0.0)
PACKAGE_VERSION="${1:-4.0.0}"
# Strip leading 'v' if caller passes v4.0.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# test_yaml.py requires PyYAML (munch[yaml] extra).
# On Python 3.13+, deselect two parametrized test_reserved_attributes cases:
#   - __firstlineno__: new int attribute added in Python 3.13 (not callable)
#   - __static_attributes__: new tuple attribute added in Python 3.13 (not callable)
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies and running munch test suite..."
    pip install "PyYAML>=5.1.0"
    local py_minor
    py_minor=$(python -c "import sys; print(sys.version_info.minor)")
    local py_major
    py_major=$(python -c "import sys; print(sys.version_info.major)")

    if [[ "$py_major" -ge 3 && "$py_minor" -ge 13 ]]; then
        log_info "Python 3.13+: deselecting test_reserved_attributes[__firstlineno__] and [__static_attributes__]"
        pytest \
            --deselect "tests/test_munch.py::test_reserved_attributes[__firstlineno__]" \
            --deselect "tests/test_munch.py::test_reserved_attributes[__static_attributes__]"
    else
        pytest
    fi
    log_info "munch test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
