#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : import-tracker
# Version       : 3.2.1
# Source repo   : https://github.com/IBM/import-tracker
# Tested on     : RHEL:9.8 (s390x); Python 3.10-3.14
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds the assigned release with the Python compatibility backport.
#   - Produces version 3.2.1+pyeco.1 and tests the installed package.
#   - Pins alchemy-logging 1.0.3 for the original upstream test fixtures.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="import-tracker"
PACKAGE_VERSION="${1:-3.2.1}"
PACKAGE_URL="https://github.com/IBM/import-tracker"
LOCAL_VERSION="3.2.1+pyeco.1"
NOARCH=false
# The standard source build emits and processes dist/*.whl before running tests.
BUILD_WHEEL=false
SETUPTOOLS_VERSION=">=77,<81"
export RELEASE_VERSION="$LOCAL_VERSION"

post_clone() {
    if [[ "$PACKAGE_VERSION" != "3.2.1" ]]; then
        echo "The compatibility backport applies to import-tracker 3.2.1" >&2
        return 1
    fi
    git apply "${SCRIPT_DIR}/python-compat.patch"
}

pre_test() {
    # The upstream fixtures expect alchemy-logging's original dependency tree.
    python -m pip install -r requirements_test.txt 'alchemy-logging==1.0.3' 
}

custom_test_command() {
    local sandbox
    sandbox=$(mktemp -d) || return 1
    (
        cd "$sandbox" || exit 1
        python - "$LOCAL_VERSION" <<'CHECK'
from pathlib import Path
from importlib.metadata import version
import sys
import import_tracker
assert version("import-tracker") == sys.argv[1], version("import-tracker")
assert Path(import_tracker.__file__).resolve().is_relative_to(Path(sys.prefix).resolve())
print("Verified installed backport", version("import-tracker"), import_tracker.__file__)
CHECK
    ) || return 1
    cp -a test "$sandbox/test" || return 1
    cd "$sandbox" || return 1
    python -m pytest -o addopts="" --junitxml="${OUTPUT_DIR}/upstream-junit.xml" test
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
