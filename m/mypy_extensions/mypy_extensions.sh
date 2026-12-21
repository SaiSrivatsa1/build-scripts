#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : mypy_extensions
# Version       : 1.0.0
# Source repo   : https://github.com/python/mypy_extensions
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
#   - mypy_extensions defines extensions to the Python standard library typing
#     module that are supported by the mypy type checker and the mypyc compiler.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags have no 'v' prefix (e.g., 1.0.0).
#   - Tests: pytest tests/testextensions.py → 10 passed on Python 3.12.
#     No extra test dependencies beyond pytest (installed by template).
#   - Fix: test_py36_class_syntax_usage asserts that TypedDict subclass
#     __annotations__ includes inherited parent annotations. Python 3.14
#     changed __annotations__ to only return the class's own annotations
#     (not inherited ones), so this test is deselected on Python 3.14+.
#   - Tracking issue: LOZPY-162
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="mypy_extensions"
PACKAGE_URL="https://github.com/python/mypy_extensions"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 1.0.0)
PACKAGE_VERSION="${1:-1.0.0}"
# Strip leading 'v' if caller passes v1.0.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Tests live at tests/testextensions.py — not matched by the template default
# glob (*/test_*.py), so we invoke pytest explicitly.
# Expected: 10 passed on Python 3.12.
# On Python 3.14+, test_py36_class_syntax_usage is deselected: it asserts
# __annotations__ includes inherited parent fields, but Python 3.14 changed
# __annotations__ to return only the class's own annotations.
# Expected: 9 passed on Python 3.14+.
# =============================================================================
custom_test_command() {
    log_info "Running mypy_extensions test suite..."
    local py_minor
    py_minor=$(python -c "import sys; print(sys.version_info.minor)")
    local py_major
    py_major=$(python -c "import sys; print(sys.version_info.major)")

    if [[ "$py_major" -ge 3 && "$py_minor" -ge 14 ]]; then
        log_info "Python 3.14+: deselecting test_py36_class_syntax_usage (inherited __annotations__ behaviour changed)"
        pytest tests/testextensions.py -v \
            --deselect tests/testextensions.py::TypedDictTests::test_py36_class_syntax_usage
    else
        pytest tests/testextensions.py -v
    fi
    log_info "mypy_extensions test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
