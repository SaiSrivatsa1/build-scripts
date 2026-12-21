#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : ujson
# Version       : 5.10.0
# Source repo   : https://github.com/ultrajson/ultrajson
# Tested on     : UBI:9.6
# Language      : Python/C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="ujson"
PACKAGE_VERSION="${1:-5.10.0}"
PACKAGE_URL="https://github.com/ultrajson/ultrajson.git"
CLONE_DIR="ujson"
PYPI_NAME="ujson"

RH_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"

LICENSE_SPDX="BSD-3-Clause"

pre_build() {
    python -m pip install "setuptools_scm[toml]>=3.4"
}

pre_test() {
    python -m pip install pytest
}

custom_test_command() {
    if [[ -d tests ]]; then
        python -m pytest --import-mode=importlib -o "addopts=" tests || return 1
    fi
    python - <<'PY'
import math
import ujson
obj = {"answer": 42, "items": [1, 2, 3], "nested": {"pi": 3.14}}
text = ujson.dumps(obj)
loaded = ujson.loads(text)
assert loaded == obj
assert math.isnan(ujson.loads(ujson.dumps(float('nan'))))
print('ujson smoke test passed')
PY
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
