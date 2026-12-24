#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pyrsistent
# Version       : v0.20.0
# Source repo   : https://github.com/tobgu/pyrsistent
# Tested on     : UBI:9.6
# Language      : Python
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
#   - pyrsistent provides persistent/immutable data structures (PVector,
#     PMap, PSet, PBag, PDeque, PRecord, PClass, etc.) inspired by Clojure.
#     It includes an optional C extension (_pvector_c) for performance; the
#     pure-Python fallback is used automatically when building as noarch.
#   - Tags use a "v" prefix e.g. "v0.20.0".
#   - Build: python -m build . --wheel (setuptools backend).
#   - Tests: pytest tests/ — all test files use *_test.py naming which the
#     template's default discovery (test_*.py glob) does not match, so a
#     custom_test_command is required to invoke pytest directly.
#     hypothesis is required for property-based vector tests.
#     tests/ must be on PYTHONPATH: string-based type specs such as
#     'class_test.Numbers' are resolved via importlib at runtime.
#   - Results: 533 passed, 103 skipped, 1 warning on Python 3.10.
#     Skips are C-extension tests (NOARCH build) and toolz optional dep.
#   - Tracking issue: LOZPY-179
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="pyrsistent"
PACKAGE_VERSION="${1:-v0.20.0}"
PACKAGE_URL="https://github.com/tobgu/pyrsistent"
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# gcc/gcc-c++ are needed to compile the optional _pvector_c C extension.
# =============================================================================
RH_DEP_PKGS="git gcc gcc-c++ python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_build
# Installs the build backend before python -m build runs.
# =============================================================================
pre_build() {
    log_info "Installing build backend..."
    pip install "setuptools>=60,<80" wheel build
}

# =============================================================================
# CALLBACK: custom_test_command
# All test files use *_test.py naming; the template's default discovery only
# matches test_*.py so pytest would never be triggered without this callback.
# hypothesis is required for tests/hypothesis_vector_test.py.
# PYTHONPATH must include tests/ so that string-based type specifications
# (e.g. 'class_test.Numbers', 'checked_map_test.FloatVector') resolve
# correctly via importlib — without it 3 tests raise CheckedKeyTypeError /
# CheckedValueTypeError / PTypeError even though the types match by name.
# Results: 533 passed, 103 skipped, 1 warning on Python 3.10.
# =============================================================================
custom_test_command() {
    pip install hypothesis
    PYTHONPATH="tests${PYTHONPATH:+:${PYTHONPATH}}" pytest tests/
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
