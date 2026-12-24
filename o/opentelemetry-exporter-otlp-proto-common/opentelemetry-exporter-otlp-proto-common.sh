#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : opentelemetry-exporter-otlp-proto-common
# Version       : v${PACKAGE_VERSION#v
# Source repo   : https://github.com/open-telemetry/opentelemetry-python
# Tested on     : UBI:9.6
# Language      : Python >=3.9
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
# PACKAGE_VERSION defaults to v${PACKAGE_VERSION#v, overridable as $1
# =============================================================================
PACKAGE_NAME="opentelemetry-exporter-otlp-proto-common"
PACKAGE_VERSION="${1:-v1.39.1}"
PACKAGE_VERSION="v${PACKAGE_VERSION#v}"
PACKAGE_URL="https://github.com/open-telemetry/opentelemetry-python"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
# Source the repository-built libprotobuf artifact through the template
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building opentelemetry-exporter-otlp-proto-common
# =============================================================================
RH_DEP_PKGS="gcc gcc-c++ git python3-devel python3-pip"
DEB_DEP_PKGS="gcc g++ git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="gcc gcc-c++ git python3-devel python3-pip"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PYPI_VERSION="${PACKAGE_VERSION#v}"
# The template remains at the monorepo root; hooks run in subshells.
# Pass the package directory to python -m build for the optional wheel phase.
WHEEL_BUILD_OPTS="exporter/opentelemetry-exporter-otlp-proto-common"

# =============================================================================
# CALLBACK: pre_test
# Install release-matched test helpers into the test virtual environment
# =============================================================================
pre_test() {
    python -m pip install ./tests/opentelemetry-test-utils
}

# =============================================================================
# CALLBACK: custom_test_command
# Run only this package's upstream tests from the monorepo root
# =============================================================================
# Targets the package test path directly; clears upstream addopts.
# s390x crashes with protobuf 6.33.6 binary wheel; pin to 5.28.0 and build
# from source (--no-binary) to avoid it. --force-reinstall bypasses pip cache.
custom_test_command() {
    python -m pip install --force-reinstall --no-cache-dir --no-binary=protobuf "protobuf==5.28.0" || return $?
    python -m pip check || return $?
    python -m pytest "exporter/opentelemetry-exporter-otlp-proto-common/tests" -o "addopts=" -q
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
