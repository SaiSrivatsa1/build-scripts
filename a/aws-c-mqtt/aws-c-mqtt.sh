#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-c-mqtt
# Version       : v0.7.13
# Source repo   : https://github.com/awslabs/aws-c-mqtt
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
#     artifact and wraps the installed prefix in a setuptools shim wheel
#
# Notes:
#   - C library built with cmake as shared libs; custom_install() publishes the
#   - aws-c-mqtt has no Python packaging of its own, so the default build fails
#   - Its AWS C dependencies are native artifacts, consumed through BUILD_DEPS
#   - C library built with cmake
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="aws-c-mqtt"
PACKAGE_VERSION="${1:-v0.7.13}"
PACKAGE_URL="https://github.com/awslabs/aws-c-mqtt"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="aws-c-mqtt"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
BUILD_DEPS="aws-c-common aws-c-cal aws-c-io aws-c-compression aws-c-http s2n-tls"
NOARCH="false"
LICENSE_SPDX="Apache-2.0"

# REQUIRED: Dependencies
RH_DEP_PKGS="cmake gcc gcc-c++ git make"
DEB_DEP_PKGS="git cmake make gcc g++"
SLES_DEP_PKGS="git cmake make gcc gcc-c++"

# OPTIONAL: Build configuration
# auditwheel locates libaws-c-mqtt.so.1.0.0 (needed by bin/elastipubsub) only via
# LD_LIBRARY_PATH, which holds the BUILD_DEPS artifacts but not this package's own
_OWN_PREFIX="${ARTIFACT_WORKSPACE:-/workspace/artifacts}/${PROVIDES_ARTIFACT}/${ARTIFACT_VERSION}"

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # The project builds its module path from the CMake variable, not the env
    cmake -S . -B _build \
        -DCMAKE_PREFIX_PATH="${CMAKE_PREFIX_PATH//:/;}" \
        -DCMAKE_INSTALL_PREFIX="${prefix}" \
        -DBUILD_SHARED_LIBS=ON || return 1
    cmake --build _build -j"$(nproc)" || return 1
    cmake --install _build || return 1

    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim so the wheel ships the
    # shared objects and headers
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/aws_c_mqtt"
    cp -r "${prefix}/." "${staging}/aws_c_mqtt/" || return 1
    rm -f "${staging}/aws_c_mqtt/env.sh" "${staging}/aws_c_mqtt/manifest.json"
    touch "${staging}/aws_c_mqtt/__init__.py"
    _copy_license "${staging}/aws_c_mqtt"

    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"

    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}" || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    ctest --test-dir _build --output-on-failure
}

export LD_LIBRARY_PATH="${_OWN_PREFIX}/lib64:${_OWN_PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
