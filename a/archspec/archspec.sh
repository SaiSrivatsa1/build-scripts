#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : archspec
# Version       : v0.2.3
# Source repo   : https://github.com/archspec/archspec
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
#   - archspec is a pure Python library that provides a flexible and
#     extensible framework for detecting and working with CPU architectures
#     and microarchitectures.
#   - The repository uses git submodules; post_clone() initialises them
#     before the build so that the embedded archspec-json data is present.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream git tags use a 'v' prefix (e.g., v0.2.3).
#   - Tests: pytest -k "not windows" → 467 passed, 2 deselected on
#     Python 3.11 and 3.12.
#   - Tracking issue: LOZPY-174
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="archspec"
PACKAGE_URL="https://github.com/archspec/archspec"
NOARCH="true"

# Upstream git tags use a 'v' prefix (e.g., v0.2.3)
PACKAGE_VERSION="${1:-v0.2.3}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_clone
# Normalises PACKAGE_VERSION: upstream tags are prefixed with 'v' (e.g.,
# v0.2.3); if the caller passes "0.2.3" without the prefix, add it so
# clone_repository can resolve the correct git tag.
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" != v* ]]; then
        PACKAGE_VERSION="v${PACKAGE_VERSION}"
    fi
}

# =============================================================================
# CALLBACK: post_clone
# archspec embeds archspec-json as a git submodule. Initialise and update
# all submodules so the data files are present before building/testing.
# =============================================================================
post_clone() {
    log_info "Initialising git submodules for archspec..."
    git submodule update --init --recursive
    log_info "Submodules initialised."
}

# =============================================================================
# CALLBACK: custom_test_command
# Runs the upstream pytest suite, excluding Windows-only tests.
# Expected: 467 passed, 2 deselected on Python 3.11 and 3.12.
# =============================================================================
custom_test_command() {
    log_info "Running archspec test suite..."
    pytest -k "not windows" -v
    log_info "archspec test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
