#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : coverage
# Version       : 7.9.1
# Source repo   : https://github.com/nedbat/coveragepy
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
#
# Notes:
#   - PyPI package name is "coverage"; GitHub project is "coveragepy"
#   - Requires Python >=3.9; community-supported on 3.10 to 3.14
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to 7.9.1, overridable as $1
# =============================================================================
PACKAGE_NAME="coverage"
PACKAGE_VERSION="${1:-7.9.1}"
PACKAGE_URL="https://github.com/nedbat/coveragepy"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
# Ensure clone directory is always in a writable path
CLONE_DIR="${WORKSPACE:-/workspace}/coverage"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building coverage
# =============================================================================
# gcc is required for the optional C tracer extension
RH_DEP_PKGS="gcc git python3-devel python3-pip"
DEB_DEP_PKGS="gcc git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="gcc git python3-devel python3-pip"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
# PyPI install/wheel name differs from the repository name
PYPI_NAME="coverage"

# =============================================================================
# CALLBACK: post_clone
# Apply patches for s390x/RHEL compatibility
# =============================================================================
post_clone() {
    log_info "Applying patch..."
    local PATCH_FILE="${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    local PATCH_URL="https://raw.githubusercontent.com/linux-on-ibm-z/build-scripts-v2/main/c/coverage/patches/coverage.patch"

    if [[ -f "$PATCH_FILE" ]]; then
        log_info "Applying local patch from ${PATCH_FILE}..."
        git apply "$PATCH_FILE"
    else
        log_info "Fetching patch from ${PATCH_URL}..."
        curl -sSL "$PATCH_URL" | git apply -
    fi
}

# =============================================================================
# CALLBACK: pre_build
# Clean up previously built wheels
# =============================================================================
pre_build() {
    rm -rf /workspace/output/coverage/*.whl
    rm -rf /workspace/output/coveragepy/*.whl
    rm -rf dist/*.whl
}

# =============================================================================
# CALLBACK: pre_test
# Install test prerequisites in the test venv
# =============================================================================
# Install test dependencies (pytest-xdist, hypothesis, astroid, click-log, etc.)
pre_test() {
    pip install flaky pytest-xdist pytest-rerunfailures exceptiongroup==1.3.0 astroid==3.3.10 click-log==0.4.0 hypothesis
}

# =============================================================================
# CALLBACK: custom_test_command
# Run the test suite using coverage to measure itself
# =============================================================================
custom_test_command() {
    # Generate test zip archives
    python igor.py zip_mods

    # Build CTracer extension in-place so local source import uses it
    python setup.py --quiet build_ext --inplace
    export COVERAGE_CORE=ctrace

    # Run pytest under coverage; unset PYTHONPATH as tests assert it is None
    env -u PYTHONPATH python -m coverage run --parallel -m pytest tests
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
