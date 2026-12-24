#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-c-s3
# Version       : v0.1.51
# Source repo   : https://github.com/awslabs/aws-c-s3.git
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
#   - C library built with cmake
#   - custom_install() publishes the artifact and wraps it in a shim wheel
#   - aws-c-s3 has no pyproject.toml or setup.py, so the default build fails
#   - Dependencies are the other aws-c-* artifacts it links, directly or via find_dependency
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="aws-c-s3"
PACKAGE_VERSION="${1:-v0.1.51}"
PACKAGE_URL="https://github.com/awslabs/aws-c-s3.git"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="aws-c-s3"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
ARTIFACT_VERSION="${ARTIFACT_VERSION//_/.}"
BUILD_DEPS="aws-c-common aws-checksums aws-c-cal aws-c-io aws-c-compression aws-c-http aws-c-sdkutils aws-c-auth aws-lc s2n-tls"
NOARCH="false"
LICENSE_SPDX="Apache-2.0"

# REQUIRED: Dependencies
RH_DEP_PKGS="cmake gcc gcc-c++ git make"
DEB_DEP_PKGS="git cmake make gcc g++"
SLES_DEP_PKGS="git cmake make gcc gcc-c++"

# CALLBACK: pre_packages
#   bin/s3 needs libaws-c-s3.so.0unstable, which lives in this package's own lib64
pre_packages() {
    export LD_LIBRARY_PATH="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")/lib64:${LD_LIBRARY_PATH}"
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # include(AwsCFlags) etc. live in aws-c-common's <libdir>/aws-c-common/cmake, which
    # CMakeLists.txt does not search (it only appends <prefix>/<libdir>/cmake)
    local common_cmake
    common_cmake="$(dirname "$(find "${ARTIFACT_WORKSPACE:-/workspace/artifacts}/aws-c-common" -name AwsCFlags.cmake 2>/dev/null | head -n 1)")"
    if [[ -z "${common_cmake}" || ! -d "${common_cmake}" ]]; then
        common_cmake="$(dirname "$(find "$(artifact_dir aws-c-common 0.8.5)" -name AwsCFlags.cmake 2>/dev/null | head -n 1)")"
    fi

    # ENABLE_NET_TESTS=OFF: the net tests need internet access and S3 credentials
    cmake -B _build -S . \
        -DCMAKE_PREFIX_PATH="${CMAKE_PREFIX_PATH//:/;}" \
        ${common_cmake:+-DCMAKE_MODULE_PATH="${common_cmake}"} \
        -DCMAKE_INSTALL_PREFIX="${prefix}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON \
        -DBUILD_TESTING=ON \
        -DENABLE_NET_TESTS=OFF \
        -DUSE_OPENSSL=OFF || return 1
    cmake --build _build --parallel "$(nproc)" || return 1
    cmake --install _build || return 1

    # Publish the artifact for consumers
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the whole installed prefix in a shim wheel
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/aws_c_s3"
    cp -r "${prefix}/." "${staging}/aws_c_s3/" || return 1
    rm -f "${staging}/aws_c_s3/env.sh" "${staging}/aws_c_s3/manifest.json"
    touch "${staging}/aws_c_s3/__init__.py"
    _copy_license "${staging}/aws_c_s3"

    # Static packaging files are read from the read-only SCRIPT_DIR
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${staging}/MANIFEST.in"

    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}" || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    # Preload system OpenSSL 3 so s2n_init() and aws-c-cal resolve the matching runtime
    # libcrypto major version instead of falling back to 1.0.2 symbols.
    local crypto_lib
    crypto_lib="$(find /usr/lib64 /lib64 -name 'libcrypto.so.3*' 2>/dev/null | head -n 1)"
    if [ -n "${crypto_lib}" ] && [ -f "${crypto_lib}" ]; then
        LD_PRELOAD="${crypto_lib}" ctest --test-dir _build --output-on-failure
    else
        LD_PRELOAD="libcrypto.so.3" ctest --test-dir _build --output-on-failure
    fi
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
