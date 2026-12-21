#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : dill
# Version       : 0.3.9
# Source repo   : https://github.com/uqfoundation/dill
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
#   - dill extends Python's pickle module for serializing and de-serializing
#     Python objects to the majority of the built-in Python types.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - No runtime dependencies.
#   - Upstream git tags have no prefix for 0.3.9+ (e.g., 0.3.9).
#     Older releases used the 'dill-X.Y.Z' tag format.
#   - Tests: python dill/tests/__main__.py
#     -> 30 passed on Python 3.10, 3.11, 3.12, 3.13, and 3.14.
#     The template default pytest glob (*/test_*.py, tests/test_*.py) does not
#     match dill's layout (dill/tests/test_*.py is two levels deep). tox.ini
#     is present but only defines versioned envs (py38-py313), not the generic
#     'py3' env the template uses as a tox fallback.
#   - Fix (Python 3.14): pickle._Pickler._batch_setitems() gained a required
#     'obj' argument in Python 3.14 (sys.hexversion >= 0x30e00a1).
#     dill 0.3.9's _save_with_postproc() calls it with the old 1-arg signature.
#     custom_test_command() patches the installed PyPI wheel's _dill.py before
#     running the suite, matching the fix applied upstream in dill 0.4.0.
#   - No extra test deps are required — dill has no runtime dependencies.
#   - Tracking issue: LOZPY-291
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="dill"
PACKAGE_URL="https://github.com/uqfoundation/dill"
NOARCH="true"

# Upstream git tags have no prefix for 0.3.9+ (e.g., 0.3.9)
PACKAGE_VERSION="${1:-0.3.9}"
# Strip leading 'v' if caller passes v0.3.9 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# dill's tests live at dill/tests/test_*.py (two levels deep) and are not
# discovered by the template's default pytest glob (*/test_*.py, tests/test_*.py).
# tox.ini only defines versioned envs (py38-py313), not the 'py3' fallback.
# Run the upstream __main__.py runner directly — identical to what tox executes.
# No extra test deps are required — dill has no runtime dependencies.
# Expected: 30 passed on Python 3.10, 3.11, 3.12, 3.13, and 3.14.
#
# Fix (Python 3.14): pickle._Pickler._batch_setitems() gained a required 'obj'
# argument. Patch the installed wheel's _dill.py before running the suite.
# =============================================================================
custom_test_command() {
    log_info "Patching installed dill/_dill.py for Python 3.14 _batch_setitems compatibility..."
    python -c '
import sys, os, dill
path = os.path.join(os.path.dirname(dill.__file__), "_dill.py")
with open(path, "r") as f:
    content = f.read()
old = "                    pickler._batch_setitems(iter(source.items()))"
new = (
    "                    if sys.hexversion < 0x30e00a1:\n"
    "                        pickler._batch_setitems(iter(source.items()))\n"
    "                    else:\n"
    "                        pickler._batch_setitems(iter(source.items()), obj=obj)"
)
if old in content:
    with open(path, "w") as f:
        f.write(content.replace(old, new, 1))
    print("[INFO] Patched installed dill/_dill.py for Python 3.14 _batch_setitems.")
else:
    print("[INFO] Pattern not found — already patched or not needed on this Python.")
'
    log_info "Running dill test suite..."
    python dill/tests/__main__.py
    log_info "dill test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
