#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : joblib
# Version       : 1.4.2
# Source repo   : https://github.com/joblib/joblib
# Tested on     : RHEL:9.8 (s390x); Python 3.10-3.14
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds the assigned release with the Python compatibility backport.
#   - Produces version 1.4.2+pyeco.4 and runs the full installed upstream test suite.
#   - The recorded PowerCore validation used 16 GiB memory and a 7200-second timeout.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="joblib"
PACKAGE_VERSION="${1:-1.4.2}"
PACKAGE_URL="https://github.com/joblib/joblib"
LOCAL_VERSION="1.4.2+pyeco.4"
NOARCH=false
# The standard source build emits and processes dist/*.whl before running tests.
BUILD_WHEEL=false
SETUPTOOLS_VERSION=">=77,<81"


post_clone() {
    if [[ "$PACKAGE_VERSION" != "1.4.2" ]]; then
        echo "The compatibility backport applies to joblib 1.4.2" >&2
        return 1
    fi
    git apply "${SCRIPT_DIR}/python-compat.patch"
}

pre_test() {
    python -m pip install pytest-timeout pytest-asyncio numpy psutil threadpoolctl lz4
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
import joblib
assert version("joblib") == sys.argv[1], version("joblib")
assert Path(joblib.__file__).resolve().is_relative_to(Path(sys.prefix).resolve())
print("Verified installed backport", version("joblib"), joblib.__file__)
CHECK
    ) || return 1
    cp conftest.py "$sandbox/upstream_conftest.py" || return 1
    cd "$sandbox" || return 1
    export OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1
    python -m pytest -p upstream_conftest --import-mode=importlib --pyargs joblib.test \
        -o addopts="" --junitxml="${OUTPUT_DIR}/upstream-junit.xml"
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
