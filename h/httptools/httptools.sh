#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : httptools
# Version       : 0.5.0
# Source repo   : https://github.com/MagicStack/httptools
# Tested on     : UBI:9.6
# Language      : Python/Cython
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds Cython extensions backed by bundled llhttp and http-parser sources
#   - Regenerates C sources with modern Cython for Python 3.13/3.14 compatibility
#   - Runs the upstream pytest suite
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="httptools"
HTTPTOOLS_REQUESTED_VERSION="${1:-0.5.0}"
PACKAGE_VERSION="${HTTPTOOLS_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/MagicStack/httptools.git"
CLONE_DIR="httptools"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="MIT"

# =============================================================================
# pre_clone: httptools release tags use a leading 'v'
# =============================================================================
pre_clone() {
    PACKAGE_VERSION="v${HTTPTOOLS_REQUESTED_VERSION#v}"
    export PACKAGE_VERSION
}

# =============================================================================
# pre_build: prepare generated C sources for Python 3.10-3.14
# =============================================================================
pre_build() {
    git submodule update --init --recursive

    # Cython 0.29-generated code does not compile on Python 3.13/3.14 due
    # to CPython C-API signature changes (e.g. _PyLong_AsByteArray). Use
    # modern Cython-generated C while still building the 0.5.0 sources.
    python -m pip install --upgrade "Cython>=3.1.0,<4.0.0"

    log_info "Regenerating httptools C sources with Cython..."
    python -m cython httptools/parser/parser.pyx
    python -m cython httptools/parser/url_parser.pyx

    # Older generated C used a direct longintrepr.h include. Python 3.11+
    # exposes it under cpython/longintrepr.h.
    for generated in httptools/parser/parser.c httptools/parser/url_parser.c; do
        if [[ -f "${generated}" ]]; then
            sed -i 's|#include "longintrepr.h"|#include <cpython/longintrepr.h>|g' "${generated}"
        fi
    done
}

# =============================================================================
# custom_test_command: run tests from /tmp so the source tree does not shadow
# the installed wheel's compiled extension modules.
# =============================================================================
custom_test_command() {
    local repo_dir="$(pwd)"
    (cd /tmp && python -I "${SCRIPT_DIR}/installed_tests.py" httptools \
        "${HTTPTOOLS_REQUESTED_VERSION#v}" "${repo_dir}" "${OUTPUT_DIR}")
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
