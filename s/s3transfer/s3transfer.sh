#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : s3transfer
# Version       : 0.11.4
# Source repo   : https://github.com/boto/s3transfer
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
#   - s3transfer is a pure Python library (PyPI: s3transfer) from Amazon Web
#     Services for managing Amazon S3 transfers. It is a dependency of boto3.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: botocore>=1.37.4,<2.0a.0.
#   - Tags use a "0." prefix with no leading 'v' (e.g., 0.11.4).
#   - Tests: pytest tests/ --ignore=tests/integration — test files are under
#     tests/unit/ and tests/functional/ (two levels deep), so the template's
#     default glob (*/test_*.py) does not find them; custom_test_command is
#     required. tests/integration/ requires a live AWS S3 connection — excluded.
#     botocore is install_requires of s3transfer — auto-installed with package.
#     pytest-mock is not used in any test file.
#   - Python 3.14: POSIX multiprocessing default changed from 'fork' to
#     'forkserver'; PIDManager in test_compat.py is locally defined and cannot
#     be pickled by forkserver. post_clone patches the test file to force 'fork'.
#   - Results: 624 passed, 72 skipped on Python 3.11 / 3.12.
#   - Tracking issue: LOZPY-184
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="s3transfer"
PACKAGE_URL="https://github.com/boto/s3transfer"
NOARCH="true"

# Upstream git tags have no 'v' prefix (e.g., 0.11.4)
PACKAGE_VERSION="${1:-0.11.4}"
# Strip leading 'v' if caller passes v0.11.4 style
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: post_clone
# Python 3.14 changed the POSIX multiprocessing default from 'fork' to
# 'forkserver'. PIDManager is locally defined in create_pid_manager() and
# cannot be pickled by forkserver. Patch the cloned test file to force 'fork'.
# =============================================================================
post_clone() {
    log_info "Applying Python 3.14 multiprocessing compatibility patch if needed..."
    python3 -c '
import sys
path = "tests/unit/test_compat.py"
try:
    with open(path, "r") as f:
        content = f.read()
    old_code = """    def create_pid_manager(self):
        class PIDManager(BaseManager):
            pass"""
    new_code = """    def create_pid_manager(self):
        class PIDManager(BaseManager):
            def __init__(self):
                import multiprocessing
                if multiprocessing.get_start_method() in ("forkserver", "spawn"):
                    ctx = multiprocessing.get_context(method="fork")
                else:
                    ctx = multiprocessing.get_context()
                super().__init__(ctx=ctx)"""
    if old_code in content:
        with open(path, "w") as f:
            f.write(content.replace(old_code, new_code))
        print("[INFO] Patched tests/unit/test_compat.py for Python 3.14 multiprocessing fix")
except FileNotFoundError:
    pass
'
}

# =============================================================================
# CALLBACK: custom_test_command
# Tests are under tests/unit/ and tests/functional/ (two levels deep) so the
# template's default glob (*/test_*.py) does not find them. tests/integration/
# requires a live AWS S3 connection and must be excluded.
# botocore is auto-installed as install_requires; pytest-mock is not needed.
# Results: 624 passed, 72 skipped on Python 3.11 / 3.12.
# =============================================================================
custom_test_command() {
    pytest tests/ --ignore=tests/integration
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
