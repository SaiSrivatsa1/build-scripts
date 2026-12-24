#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : graphviz
# Version       : 0.20.3
# Source repo   : https://github.com/xflr6/graphviz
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
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to 0.20.3, overridable as $1
# =============================================================================
PACKAGE_NAME="graphviz"
PACKAGE_VERSION="${1:-0.20.3}"
PACKAGE_URL="https://github.com/xflr6/graphviz"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# curl retrieves the patch when it is not available locally
# System packages needed for building graphviz
# =============================================================================
RH_DEP_PKGS="git curl python3-devel python3-pip graphviz"
DEB_DEP_PKGS="git curl python3-dev python3-pip python3-venv graphviz"
SLES_DEP_PKGS="git curl python3-devel python3-pip graphviz"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PYPI_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# CALLBACK: post_clone
# Applies patches after the repository is checked out
# =============================================================================
post_clone() {
    # Widen the sfdp xfail marker to cover Linux as well as Windows.
    # The RHEL UBI 9 RPM (graphviz-2.44.0) lacks the triangulation library,
    # causing test_pipe[sfdp-svg-...] to fail with returncode=1.
    # See: https://gitlab.com/graphviz/graphviz/-/issues/1269
    log_info "Applying patch for sfdp xfail Linux compatibility..."
    local PATCH_FILE="${SCRIPT_DIR}/patches/graphviz_0.20.3.patch"
    local PATCH_URL="https://raw.githubusercontent.com/linux-on-ibm-z/build-scripts-v2/main/g/graphviz/patches/graphviz_0.20.3.patch"

    if [[ -f "$PATCH_FILE" ]]; then
        log_info "Applying local patch from ${PATCH_FILE}..."
        if ! git apply --reverse --check "$PATCH_FILE" 2>/dev/null; then
            git apply "$PATCH_FILE"
        fi
    else
        log_info "Fetching patch from ${PATCH_URL}..."
        curl -sSL "$PATCH_URL" | git apply -
    fi
}

# =============================================================================
# CALLBACK: pre_test
# Installs test prerequisites before the test phase
# =============================================================================
pre_test() {
    python -m pip install "graphviz[test]==${PYPI_VERSION}"
}

# =============================================================================
# CALLBACK: custom_test_command
# Replaces the template's default test command
# =============================================================================
custom_test_command() {
    (cd "${PWD}/tests" && python -m pytest . -o "addopts=" -q)
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
