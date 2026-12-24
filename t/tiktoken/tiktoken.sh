#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tiktoken
# Version       : 0.11.0
# Source repo   : https://github.com/openai/tiktoken
# Tested on     : UBI:9.8
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Sai-Sindhuri-Avulamanda <Sai.Sindhuri.Avulamanda@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - Python package from openai built with pep517 (setuptools-rust, PyO3)
#   - Compiled extension makes the wheel architecture-specific
#   - Rust extension module with Python bindings
#   - No extra system packages needed (container toolchain suffices)
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="tiktoken"
PACKAGE_VERSION="${1:-0.11.0}"
PACKAGE_URL="https://github.com/openai/tiktoken"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    pip install "setuptools-rust>=1.5.2" || return 1
}

# CALLBACK: pre_test: installs test prerequisites
pre_test() {
    pip install hypothesis || return 1
}

# CALLBACK: custom_test_command
#   tiktoken/ package (no compiled _tiktoken) does not shadow the installed wheel.
# Mirrors upstream's test-command: pytest {project}/tests --import-mode=append
custom_test_command() {
    local tests="${PWD}/tests"
    local rundir
    rundir="$(mktemp -d)" || return 1
    ( cd "${rundir}" && python -m pytest "${tests}" --import-mode=append -o "addopts=" )
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
