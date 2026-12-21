#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : opentelemetry-sdk
# Version       : 1.39.1 (source tag v1.39.1)
# Source repo   : https://github.com/open-telemetry/opentelemetry-python
# Target        : UBI 9.6 / s390x
# Language      : Python >=3.9
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
#
# Disclaimer    : Target-platform validation on UBI 9.6 / s390x is pending.
# ==========      Local validation used Python 3.12 on macOS. Other package
#                 versions and distributions may require adjustments.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to source tag v1.39.1, overridable as $1
# =============================================================================
PACKAGE_NAME="opentelemetry-sdk"
PACKAGE_VERSION="${1:-v1.39.1}"
PACKAGE_VERSION="v${PACKAGE_VERSION#v}"
PYPI_VERSION="${PACKAGE_VERSION#v}"
PACKAGE_URL="https://github.com/open-telemetry/opentelemetry-python"

# =============================================================================
# OPTIONAL: Build configuration
# Install the published noarch wheel for tests
# =============================================================================
NOARCH="true"

# The template remains at the monorepo root; hooks run in subshells.
# Pass the package directory to python -m build for the optional wheel phase.
WHEEL_BUILD_OPTS="opentelemetry-sdk"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for opentelemetry-sdk
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_test
# Install release-matched test helpers into the test virtual environment
# =============================================================================
pre_test() {
    python -m pip install ./tests/opentelemetry-test-utils psutil
}

# =============================================================================
# CALLBACK: custom_test_command
# Run only this package's upstream tests from the monorepo root
# =============================================================================
custom_test_command() {
    python -m pytest "opentelemetry-sdk/tests" -o "addopts=" -q
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
