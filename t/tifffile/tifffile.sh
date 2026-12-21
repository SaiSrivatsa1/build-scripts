#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tifffile
# Version       : 2025.3.30
# Source repo   : https://github.com/cgohlke/tifffile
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
#   - tifffile is a pure Python library (PyPI: tifffile) for reading and
#     writing TIFF and BigTIFF files. It supports a wide variety of TIFF
#     flavours including OME-TIFF, ImageJ, and multidimensional arrays.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime dep: numpy.
#   - Upstream git tags use a 'v' prefix (e.g., v2025.3.30); the bare version
#     (e.g., 2025.3.30) is used for the PyPI install.
#   - Tests: pytest tests/test_tifffile.py -x -q.
#     Optional deps (imagecodecs) enable additional codec tests; they are
#     installed if available but their absence does not fail the suite.
#   - Tracking issue: LOZPY-TBD
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="tifffile"
PACKAGE_URL="https://github.com/cgohlke/tifffile"
NOARCH="true"

# Upstream git tags use a 'v' prefix (e.g., v2025.3.30).
PACKAGE_VERSION="${1:-2025.3.30}"
# Strip leading 'v' so we work with a bare number (e.g., 2025.3.30)
PACKAGE_VERSION="${PACKAGE_VERSION#v}"
# Pin PYPI_VERSION now, before pre_clone adds the 'v' prefix for git checkout.
PYPI_VERSION="${PACKAGE_VERSION}"

# =============================================================================
# CALLBACK: pre_clone
# Add the 'v' prefix required by the upstream git tag (e.g., 2025.3.30 → v2025.3.30).
# =============================================================================
pre_clone() {
    PACKAGE_VERSION="v${PACKAGE_VERSION}"
}

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs runtime and test dependencies then runs the tifffile test suite.
# imagecodecs provides optional codec support and is installed when available;
# its absence is non-fatal and codec tests will be skipped automatically.
# Expected: majority of tests pass on Python 3.10+ with numpy installed.
# =============================================================================
custom_test_command() {
    log_info "Installing tifffile test dependencies..."
    pip install pytest "numpy>=1.19"
    # imagecodecs is optional — failure here is non-fatal
    pip install imagecodecs 2>/dev/null || \
        log_info "imagecodecs not available; codec tests will be skipped."
    log_info "Running tifffile test suite..."
    pytest tests/test_tifffile.py -x -q
    log_info "tifffile test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
