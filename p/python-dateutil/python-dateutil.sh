#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : python-dateutil
# Version       : 2.9.0
# Source repo   : https://github.com/dateutil/dateutil
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Aritrika Ghosh <aritrika@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - pytest.mark.no_cover must be registered; newer pytest treats unknown marks
#     as errors during collection (INTERNALERROR in conftest.py line 20).
#   - coverage.tracer C extension is absent in the build environment, causing
#     pytest-cov / tox to crash with CoverageWarning (no-ctracer).
#   - tests/property/test_isoparse_prop.py requires the 'hypothesis' library;
#     installed via pre_test hook.
#   - All issues are handled via custom_test_command + pre_test hook.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to 2.9.0, overridable as $1
# =============================================================================
PACKAGE_NAME="python-dateutil"
PACKAGE_VERSION="${1:-2.9.0}"
PACKAGE_URL="https://github.com/dateutil/dateutil"

# =============================================================================
# OPTIONAL: Build configuration
# Pure-Python package; install directly from PyPI
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="tzdata"

# =============================================================================
# Install test dependencies not covered by the template's default venv setup
# =============================================================================
pre_test() {
    pip install hypothesis freezegun
}

# =============================================================================
# CUSTOM TEST: runs pytest directly (not tox) to avoid --cov crashes, unknown-
# mark errors, and cache teardown failures. test_tzlocal_local_time_trim_colon
# is deselected because /etc/localtime cannot be created in a rootless container
# (non-root user; ln fails with Permission denied) — environment limitation only.
# =============================================================================
custom_test_command() {
    python -m pytest tests \
        -o "addopts=" \
        -o "filterwarnings=ignore" \
        -o "markers=no_cover: marks tests excluded from coverage" \
        -p no:cacheprovider \
        --deselect tests/test_tz.py::test_tzlocal_local_time_trim_colon \
        -W ignore \
        -q
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
