#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : oracledb
# Version       : 2.2.1
# Source repo   : https://github.com/oracle/python-oracledb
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
#   - python-oracledb contains C extensions compiled via Cython.
#   - Architecture dependent — NOARCH=false.
#   - Upstream git tags use a 'v' prefix (e.g., v2.2.1).
#   - Cython>=3.0 is required at build time; installed via pre_build().
#   - tests/test_env.py calls input() at module-level to ask for DB
#     credentials. Setting PYO_TEST_DRIVER_MODE=thin bypasses the interactive
#     prompt so pytest can collect the module without stdin capture errors.
#   - Only test_1000_module.py (offline, no DB) is run; all other test files
#     require a live Oracle Database instance.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="oracledb"
PACKAGE_URL="https://github.com/oracle/python-oracledb"
NOARCH="false"

PACKAGE_VERSION="${1:-2.2.1}"
PACKAGE_VERSION="${PACKAGE_VERSION#v}"
PYPI_VERSION="${PACKAGE_VERSION}"
PACKAGE_VERSION="v${PACKAGE_VERSION}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip gcc gcc-c++"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv build-essential"
SLES_DEP_PKGS="git python3 python3-devel python3-pip gcc gcc-c++"

# =============================================================================
# CALLBACK: pre_build
# Cython>=3.0 is required by oracledb's build backend; install it before
# python -m build runs so --no-isolation can find it.
# =============================================================================
pre_build() {
    log_info "Installing cython for compilation..."
    pip install "cython>=3.0"
}

# =============================================================================
# CALLBACK: custom_test_command
# Set PYO_TEST_DRIVER_MODE=thin so test_env.py skips interactive prompts.
# Only test_1000_module.py is run (offline); all other tests need a live DB.
# =============================================================================
custom_test_command() {
    log_info "Running oracledb offline unit tests..."
    python3 -c "import oracledb; print(f'oracledb version: {oracledb.__version__}')"
    PYO_TEST_DRIVER_MODE=thin pytest tests/test_1000_module.py -v
    log_info "oracledb test completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
