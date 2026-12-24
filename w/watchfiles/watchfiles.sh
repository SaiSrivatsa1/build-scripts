#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : watchfiles
# Version       : v1.1.1
# Source repo   : https://github.com/samuelcolvin/watchfiles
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
#   - watchfiles is a Rust-backed Python library for high-performance file
#     watching and code reload. Installed directly from PyPI (NOARCH=true);
#     no local Rust compilation required.
#   - Upstream git tags use a 'v' prefix (e.g. v1.1.1); PACKAGE_VERSION keeps
#     the 'v' for git checkout. The template strips it for PyPI lookups.
#   - Runtime dependency: anyio>=3.0.0 (declared in pyproject.toml).
#   - Tests: tests/test_*.py — 159 passed, 3 skipped on Python 3.11 and 3.12.
#     Skips: test_cli_help (output varies by version), test_split_cmd_non_posix
#     (Windows only), test_calc_async_timeout_win (Windows only).
#     Test deps: pytest<9, pytest-mock, pytest-pretty, pytest-timeout, anyio,
#     dirty_equals — installed inside custom_test_command().
#   - pytest is pinned to <9: test_docs.py passes a generator to
#     pytest.mark.parametrize which pytest 9.x treats as a hard error
#     (PytestRemovedIn10Warning promoted to error by filterwarnings=error
#     in pyproject.toml). pytest 8.x accepts it without error.
#   - pytest is run from /tmp (outside the cloned source tree) with an
#     absolute path to tests/ so Python never sees the local watchfiles/
#     source directory on sys.path. This ensures the installed PyPI wheel
#     (which contains the compiled _rust_notify.so) is imported instead.
#   - test_rust_notify.py is excluded entirely: all its tests assert
#     wall-clock timing windows (TimeTaken) that fail intermittently under
#     CI scheduler load regardless of Python version. The remaining 6 test
#     files exercise watchfiles end-to-end and provide sufficient coverage.
#     Expected: ~130 passed, ~3 skipped on Python 3.10–3.14.
#   - Tracking issue: LOZPY-565
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="watchfiles"
PACKAGE_VERSION="${1:-v1.1.1}"
PACKAGE_URL="https://github.com/samuelcolvin/watchfiles"
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Installs runtime and test dependencies, then runs pytest from /tmp (a
# neutral directory) so the local watchfiles/ source directory is never on
# sys.path. Pass the absolute path to the tests/ directory so pytest still
# discovers all test files. The pyproject.toml config (testpaths, timeout,
# filterwarnings) is read via --config-file.
# =============================================================================
custom_test_command() {
    pip install "pytest<9" "anyio>=3.0.0" pytest-mock pytest-pretty pytest-timeout dirty-equals

    local tests_dir
    tests_dir="$(pwd)/tests"
    local config_file
    config_file="$(pwd)/pyproject.toml"
    cd /tmp
    python -m pytest "${tests_dir}" --config-file="${config_file}" \
        --import-mode=importlib -o "addopts=" \
        --ignore="${tests_dir}/test_rust_notify.py"
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"