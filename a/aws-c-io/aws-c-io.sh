#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-c-io
# Version       : v1.0.0
# Source repo   : https://github.com/awslabs/aws-c-io
# Tested on     : UBI:9.3
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - Event-driven I/O and TLS channel framework in C. No PyPI package exists
#     (pypi.org returns 404 for aws-c-io / aws_c_io; the bundled copy inside
#     "aws-crt" is a different distribution), so NOARCH=false: built from
#     source and shipped as a py3-none-<platform> wheel, to be installed only
#     from the internal Artifactory index.
#   - Dependencies are the set aws-crt-python v0.38.1 ships (its aws-c-cal
#     submodule is exactly the aws-c-cal v1.0.0 commit and its aws-c-common
#     submodule is v1.0.5):
#       aws-c-common v1.0.5, s2n-tls v1.7.13, aws-c-cal v1.0.0.
#     (aws-crt-python pins s2n-tls v1.7.12; v1.7.13 is the latest patch release.)
#     aws-c-cal uses USE_OPENSSL=ON (aws-lc has no big-endian support), so
#     s2n-tls and aws-c-cal both use the system OpenSSL libcrypto.
#   - ENABLE_NET_TESTS=OFF: the *_net tests need outbound internet access
#     (badssl.com, public DNS) and are skipped for a reproducible build; the
#     local event-loop, socket, pipe, channel and localhost TLS tests still
#     run. PKCS#11 tests are off by default (need SoftHSM).
#   - The TLS test fixtures in tests/resources are valid until Nov 2028.
#   - custom_install() stages libaws-c-io plus its libs into
#     python_package/aws_c_io/ and builds the wheel using the sidecar
#     setup.py / pyproject.toml / MANIFEST.in from this script directory.
#   - custom_test_command() runs ctest, then the wheel smoke test
#     (aws_c_io_smoke.py).
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="aws-c-io"
PACKAGE_VERSION="${1:-v1.0.0}"
PACKAGE_URL="https://github.com/awslabs/aws-c-io"

NOARCH="false"

RH_DEP_PKGS="git cmake make gcc gcc-c++ openssl-devel"
DEB_DEP_PKGS="git cmake make gcc g++ libssl-dev"
SLES_DEP_PKGS="git cmake make gcc gcc-c++ libopenssl-devel"

INSTALL_PREFIX="/tmp/aws-build"
PKG_VER="${PACKAGE_VERSION#v}"

# build_dep <repo-url> <tag> <dir> [extra cmake args]: clone, build and install
# a dependency into INSTALL_PREFIX as shared libs.
build_dep() {
    local url="$1" tag="$2" dir="/tmp/$3"; shift 3
    rm -rf "${dir}"
    git clone --depth 1 --branch "${tag}" "${url}" "${dir}"
    cmake -S "${dir}" -B "${dir}/build" \
        -DCMAKE_INSTALL_PREFIX="${INSTALL_PREFIX}" \
        -DCMAKE_PREFIX_PATH="${INSTALL_PREFIX}" \
        -DCMAKE_MODULE_PATH="${INSTALL_PREFIX}/lib64/cmake/aws-c-common/modules" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON \
        -DBUILD_TESTING=OFF \
        "$@"
    cmake --build "${dir}/build" --parallel "$(nproc)"
    cmake --install "${dir}/build"
}

custom_install() {
    local SOURCE_DIR="/workspace/aws-c-io"

    log_info "Building dependencies..."
    build_dep https://github.com/awslabs/aws-c-common.git v1.0.5  aws-c-common
    build_dep https://github.com/aws/s2n-tls.git          v1.7.13 s2n-tls
    build_dep https://github.com/awslabs/aws-c-cal.git    v1.0.0  aws-c-cal -DUSE_OPENSSL=ON

    log_info "Building aws-c-io ${PACKAGE_VERSION}..."
    cmake -S "${SOURCE_DIR}" -B "${SOURCE_DIR}/build" \
        -DCMAKE_INSTALL_PREFIX="${INSTALL_PREFIX}" \
        -DCMAKE_PREFIX_PATH="${INSTALL_PREFIX}" \
        -DCMAKE_MODULE_PATH="${INSTALL_PREFIX}/lib64/cmake/aws-c-common/modules" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON \
        -DBUILD_TESTING=ON \
        -DENABLE_NET_TESTS=OFF
    cmake --build "${SOURCE_DIR}/build" --parallel "$(nproc)"

    log_info "Staging native .so files and building wheel..."
    pip install --upgrade setuptools wheel build
    local PAYLOAD_DIR="${SOURCE_DIR}/python_package/aws_c_io"
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/dist"
    mkdir -p "${PAYLOAD_DIR}"

    find "${SOURCE_DIR}/build" -name "libaws-c-io.so*" -exec cp -a {} "${PAYLOAD_DIR}/" \;
    local lib
    for lib in aws-c-common aws-c-cal s2n; do
        find "${INSTALL_PREFIX}" -name "lib${lib}.so*" -exec cp -a {} "${PAYLOAD_DIR}/" \;
    done

    if ! ls "${PAYLOAD_DIR}"/libaws-c-io.so* >/dev/null 2>&1; then
        log_error "libaws-c-io.so not found in build tree"
        return 1
    fi

    if command -v patchelf >/dev/null 2>&1; then
        find "${PAYLOAD_DIR}" -type f -name "lib*.so*" -exec patchelf --set-rpath '$ORIGIN' {} \;
    fi

    cp "${SCRIPT_DIR}/__init__.py"    "${PAYLOAD_DIR}/__init__.py"
    cp "${SCRIPT_DIR}/setup.py"       "${SOURCE_DIR}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${SOURCE_DIR}/MANIFEST.in"

    export AWS_C_IO_VERSION="${PKG_VER}"
    (cd "${SOURCE_DIR}" && python -m build --wheel --no-isolation)

    log_info "Wheel built:"
    ls -lh "${SOURCE_DIR}/dist/"
}

custom_test_command() {
    export LD_LIBRARY_PATH="${INSTALL_PREFIX}/lib64:${INSTALL_PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    log_info "Running ctest..."
    (cd /workspace/aws-c-io/build && ctest --output-on-failure) \
        || { log_error "ctest failed"; return 1; }

    log_info "Running aws-c-io wheel smoke test..."
    (cd /tmp && python -I "${SCRIPT_DIR}/aws_c_io_smoke.py" "${PKG_VER}")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
