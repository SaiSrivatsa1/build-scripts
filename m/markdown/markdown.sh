#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : markdown
# Version       : 3.7
# Source repo   : https://github.com/Python-Markdown/markdown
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
# PACKAGE_VERSION defaults to 3.7, overridable as $1
# =============================================================================
PACKAGE_NAME="markdown"
PACKAGE_VERSION="${1:-3.7}"
PACKAGE_URL="https://github.com/Python-Markdown/markdown"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building markdown
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: post_clone
# Apply the Markdown 3.7 parser compatibility backport.
# =============================================================================
post_clone() {
    if [[ "${PACKAGE_VERSION}" == "3.7" ]]; then
        # CPython's HTMLParser changed comment and tag-end handling in 3.12+,
        # causing test_raw_missing_close_bracket and test_unclosed_comment to
        # fail (upstream issue #1537, reproduced on 3.7 with Python 3.12.13).
        # The patch backports the htmlparser fixes from the upstream main branch.
        log_info "Applying patch for Python 3.12+ HTML parser compatibility..."
        local PATCH_FILE="${SCRIPT_DIR}/patches/markdown_3.7.patch"
        local PATCH_URL="https://raw.githubusercontent.com/linux-on-ibm-z/build-scripts/main/m/markdown/patches/markdown_3.7.patch"

        if [[ -f "$PATCH_FILE" ]]; then
            log_info "Applying local patch from ${PATCH_FILE}..."
            git apply "$PATCH_FILE"
        else
            log_info "Fetching patch from ${PATCH_URL}..."
            curl -sSL "$PATCH_URL" | git apply -
        fi
    fi
}

# =============================================================================
# CALLBACK: pre_test
# Installs test prerequisites before the test phase
# =============================================================================
pre_test() {
    python -m pip install pyyaml pygments
}

# =============================================================================
# CALLBACK: custom_test_command
# Replaces the template's default test command
# =============================================================================
custom_test_command() {
    # Preload the installed wheel before unittest adds the checkout to sys.path.
    local checkout="$PWD"
    (cd /tmp && python - "$checkout" <<'PYTEST'
import os
import sys
import unittest
import markdown
assert "site-packages" in markdown.__file__, markdown.__file__
os.chdir(sys.argv[1])
suite = unittest.defaultTestLoader.discover("tests")
result = unittest.TextTestRunner(verbosity=1).run(suite)
sys.exit(not result.wasSuccessful())
PYTEST
    )
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
