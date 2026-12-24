#!/bin/bash -e

# -----------------------------------------------------------------------------
# Package       : opentelemetry-proto
# Version       : v1.39.1
# Source repo   : https://github.com/open-telemetry/opentelemetry-python
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License 2.0
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - opentelemetry-proto contains the Protocol Buffer definitions for
#     the OpenTelemetry Protocol (OTLP).
#   - The package is available on PyPI as "opentelemetry-proto".
#   - NOARCH=true is being used for this build validation.
#   - opentelemetry-proto is a sub-package inside the opentelemetry-python
#     monorepo. The template clones the monorepo root; tests live under the
#     opentelemetry-proto/ subdirectory, so custom_test_command cd's into it.
# -----------------------------------------------------------------------------

# Get the directory containing this script.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# -----------------------------------------------------------------------------
# Package metadata
# -----------------------------------------------------------------------------

PACKAGE_NAME="opentelemetry-proto"
PACKAGE_VERSION="${1:-v1.39.1}"
PACKAGE_URL="https://github.com/open-telemetry/opentelemetry-python"

# Pure Python package available from PyPI
NOARCH="true"

# -----------------------------------------------------------------------------
# System dependencies
# -----------------------------------------------------------------------------

RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# -----------------------------------------------------------------------------
# Test
# -----------------------------------------------------------------------------

custom_test_command() {
    log_info "Running opentelemetry-proto tests..."

    cd opentelemetry-proto

    pytest -v tests/test_proto.py
}

# -----------------------------------------------------------------------------
# Source the common Python build/test template.
# -----------------------------------------------------------------------------

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
