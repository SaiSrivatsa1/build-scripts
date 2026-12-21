#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : dask-core
# Version       : 2024.5.0
# Source repo   : https://github.com/dask/dask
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
#   - dask is a pure Python library (PyPI: dask) for parallel and distributed
#     computing with a familiar NumPy/pandas-like API. The "core" install
#     (no extras) covers the base scheduler and delayed/bag APIs.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - PyPI package name is "dask"; the repo/tracking name used here is
#     "dask-core" to reflect the base install without optional extras.
#   - Upstream git tags have no 'v' prefix (e.g., 2024.5.0).
#   - Tests: pytest dask/tests/ -x -q (core scheduler + delayed tests).
#     Heavy optional-extra tests (distributed, dataframe) are excluded to
#     avoid pulling in large optional dependencies in CI.
#   - Tracking issue: LOZPY-TBD
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="dask-core"
PACKAGE_URL="https://github.com/dask/dask"
NOARCH="true"
PYPI_NAME="dask"

# Upstream git tags have no 'v' prefix (e.g., 2024.5.0)
PACKAGE_VERSION="${1:-2024.5.0}"
# Strip leading 'v' if caller passes v2024.5.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs test dependencies then runs the dask core test suite.
# numpy, pandas, and toolz are required by the majority of dask's core tests.
# pytest-rerunfailures handles occasional flaky scheduler tests in CI.
# Tests requiring optional extras (distributed, dataframe, diagnostics) are
# excluded to keep CI fast and dependency-light.
# Expected: ~500+ passed on Python 3.10+.
# =============================================================================
custom_test_command() {
    log_info "Installing dask-core test dependencies..."
    pip install pytest pytest-rerunfailures \
        "numpy>=1.21" "pandas>=1.3" "toolz>=0.10.0" \
        "cloudpickle>=1.5.0" "fsspec>=2021.09.0" \
        "partd>=1.2.0" "pyyaml>=5.3.1" "packaging>=20.0"
    log_info "Running dask core test suite..."
    pytest dask/tests/ \
        --ignore=dask/tests/test_distributed.py \
        -x -q
    log_info "dask-core test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
