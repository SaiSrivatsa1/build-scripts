#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : opentelemetry-semantic-conventions
# Version       : 0.60b1 (source tag v1.39.1)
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
PACKAGE_NAME="opentelemetry-semantic-conventions"
PACKAGE_VERSION="${1:-v1.39.1}"
# The distribution version (0.60b1) differs from the source tag (v1.39.1).
# Accept either form for this release and keep checkout and PyPI versions paired.
case "$PACKAGE_VERSION" in
    0.60b1|v0.60b1|1.39.1|v1.39.1) PACKAGE_VERSION="v1.39.1" ;;
    *) echo "Unsupported semantic-conventions release: $PACKAGE_VERSION (expected 0.60b1 or v1.39.1)" >&2; exit 1 ;;
esac
PYPI_VERSION="0.60b1"
PACKAGE_URL="https://github.com/open-telemetry/opentelemetry-python"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
NOARCH="true"

# The template remains at the monorepo root; hooks run in subshells.
# Pass the package directory to python -m build for the optional wheel phase.
WHEEL_BUILD_OPTS="opentelemetry-semantic-conventions"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for opentelemetry-semantic-conventions
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Run only this package's upstream tests from the monorepo root
# =============================================================================
# Explicit selection avoids repository-wide discovery or the full tox matrix.
# Clear upstream addopts so this command controls pytest output.
custom_test_command() {
    python -m pytest "opentelemetry-semantic-conventions/tests" -o "addopts=" -q
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
