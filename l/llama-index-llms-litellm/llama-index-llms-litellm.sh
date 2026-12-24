#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : llama-index-llms-litellm
# Version       : v0.14.25
# Source repo   : https://github.com/run-llama/llama_index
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
#   - The monorepo root pyproject is a different project, so the integration is built explicitly
#   - Build-system requirement hatchling is installed for --no-isolation; tests need pytest-asyncio and respx
#   - System packages: toolchain, zlib/libjpeg headers and rust/cargo, as numpy, pillow and tiktoken build from source on s390x
#   - Pure-Python library from run-llama, no compiled extension
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="llama-index-llms-litellm"
PACKAGE_VERSION="${1:-v0.14.25}"
PACKAGE_URL="https://github.com/run-llama/llama_index"

# REQUIRED: Dependencies
RH_DEP_PKGS="gcc gcc-c++ cargo libjpeg-turbo-devel rust zlib-devel"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# OPTIONAL: Build configuration
PACKAGE_DIR="llama-index-integrations/llms/llama-index-llms-litellm"

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    pip install hatchling
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    python -m build --wheel --no-isolation --outdir "${PWD}/dist" "${PWD}/${PACKAGE_DIR}" || return 1
    ls dist/*.whl > /dev/null || return 1
}

# CALLBACK: pre_test: installs test prerequisites
pre_test() {
    pip install pytest-asyncio "respx>=0.22.0,<0.23"
}

# CALLBACK: custom_test_command
#   Run from a copy outside the source tree so llama_index/ there cannot shadow the installed wheel.
custom_test_command() {
    local _tests="${PWD}/wheel-tests"
    rm -rf "${_tests}"
    mkdir "${_tests}" || return 1
    cp -r "${PACKAGE_DIR}/tests" "${_tests}/" || return 1
    ( cd "${_tests}" && python -m pytest -v tests )
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
