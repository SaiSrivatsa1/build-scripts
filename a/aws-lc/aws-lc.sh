#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-lc
# Version       : v1.61.4
# Source repo   : https://github.com/aws/aws-lc
# Tested on     : UBI:9.8
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Keerthana G R <Keerthana.G.R@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - C/C++ crypto library built with cmake (libcrypto, libssl and the unit tests)
#   - custom_install() publishes the artifact and wraps it in a shim wheel
#   - aws-lc has no Python packaging, so the default build cannot be used
#   - C++ library built with cmake
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="aws-lc"
PACKAGE_VERSION="${1:-v1.61.4}"
PACKAGE_URL="https://github.com/aws/aws-lc"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="aws-lc"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
ARTIFACT_VERSION="${ARTIFACT_VERSION//_/.}"
LICENSE_SPDX="Apache-2.0"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # Configure, build (libraries and unit tests) and install into the artifact prefix
    cmake -B _build -S . \
        -DCMAKE_INSTALL_PREFIX="${prefix}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_TESTING=ON \
        -DBUILD_LIBSSL=ON \
        -DBUILD_SHARED_LIBS=ON \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
        -DCMAKE_C_FLAGS="-fPIC -march=z14 -mtune=z14 -O2" \
        -DCMAKE_CXX_FLAGS="-fPIC -march=z14 -mtune=z14 -O2" || return 1
    cmake --build _build --parallel "$(nproc)" || return 1
    cmake --install _build || return 1

    # Publish the artifact for consumers
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim so the wheel ships the
    # shared objects and headers
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/aws_lc"
    cp -r "${prefix}/." "${staging}/aws_lc/" || return 1
    rm -f "${staging}/aws_lc/env.sh" "${staging}/aws_lc/manifest.json"
    touch "${staging}/aws_lc/__init__.py"
    _copy_license "${staging}/aws_lc"

    # Static packaging files come from SCRIPT_DIR (read-only bind-mount)
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"

    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}" || return 1
    ls "${PWD}"/dist/*.whl > /dev/null || return 1
}

# CALLBACK: custom_test_command
#   Same native test binaries as the validated loz_test.sh. integration_test is
# not run: it contacts the Amazon Trust Services OCSP responder over the network.
custom_test_command() {
    export TMPDIR=/tmp
    local bin
    for bin in _build/crypto/crypto_test _build/ssl/ssl_test; do
        [[ -x "${bin}" ]] || { echo "Missing test binary: ${bin}"; return 1; }
        "${bin}" || return 1
    done
}

# Log line "heal: error while streaming output: 'charmap' codec can't decode byte 0x81" follows
# pip's "Downloading pip-26.3-py3-none-any.whl (2.0 MB)" progress bar, which is drawn with UTF-8 box characters
export PIP_PROGRESS_BAR=off

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
