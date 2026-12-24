#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : threadpoolctl
# Version       : 3.6.0
# Source repo   : https://github.com/joblib/threadpoolctl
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
#   - threadpoolctl provides Python helpers to limit the number of threads used
#     in threadpool-backed native libraries (OpenBLAS, MKL, OpenMP) commonly
#     used in scientific computing.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - No runtime dependencies.
#   - Upstream git tags have no 'v' prefix (e.g., 3.6.0).
#   - Tests: pytest → 25 passed, 45 skipped on Python 3.11 and 3.12.
#     Skips: Cython OpenMP helper extensions (not compiled), and tests
#     requiring numpy/scipy/openblas (absent in CI).
#   - Fix: tests/test_threadpoolctl.py::test_architecture hard-codes a list of
#     expected OpenBLAS CPU architectures that does not include s390x ("z14").
#     post_clone() patches the list to add "z14" for IBM Z compatibility.
#   - Tracking issue: LOZPY-243
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="threadpoolctl"
PACKAGE_URL="https://github.com/joblib/threadpoolctl"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 3.6.0)
PACKAGE_VERSION="${1:-3.6.0}"
# Strip leading 'v' if caller passes v3.6.0 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: post_clone
# tests/test_threadpoolctl.py::test_architecture asserts that any detected
# OpenBLAS architecture is in a hard-coded allowlist. On IBM Z (s390x) the
# architecture is reported as "z14", which is absent from the upstream list.
# Add "z14" to the expected_openblas_architectures tuple so the test passes
# on s390x without skipping or failing.
# =============================================================================
post_clone() {
    log_info "Patching test_threadpoolctl.py: adding 'z14' to expected_openblas_architectures..."
    sed -i 's/"zen",/"zen",\n        "z14",/' \
        tests/test_threadpoolctl.py
    log_info "Patch applied."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
