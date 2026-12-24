#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-c-http
# Version       : v0.6.25
# Source repo   : https://github.com/awslabs/aws-c-http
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
#   - C99 implementation of HTTP/1.1 and HTTP/2. No real PyPI package exists:
#     the "aws-c-http" name on pypi.org is a 0.0.1 dependency-confusion
#     placeholder (Cycode) with no library and no 0.6.25 release. So
#     NOARCH=false: built from source and shipped as a py3-none-<platform>
#     wheel, to be installed only from the internal Artifactory index.
#   - Dependencies are pinned to the versions aws-crt-cpp v0.18.16 ships with
#     this release (its aws-c-http submodule is the v0.6.25 commit 2c5a2a7):
#       aws-c-common v0.8.5, s2n-tls v1.3.27, aws-c-cal v0.5.20,
#       aws-c-io v0.13.10, aws-c-compression v0.2.16.
#     aws-c-cal uses USE_OPENSSL=ON (aws-lc has no big-endian support).
#   - tests/resources/unittests.crt (self-signed TLS fixture) expired in 2023;
#     custom_install() regenerates it with openssl before building the tests.
#   - ENABLE_NET_TESTS=OFF: the *_net tests need outbound internet access
#     (tls_download_*, connection_manager_*) and are skipped for a
#     reproducible build; all offline H1/H2/HPACK/websocket tests still run.
#   - custom_install() stages libaws-c-http plus its libs into
#     python_package/aws_c_http/ and builds the wheel using the sidecar
#     setup.py / pyproject.toml / MANIFEST.in from this script directory.
#   - custom_test_command() runs ctest, then the wheel smoke test
#     (aws_c_http_smoke.py).
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="aws-c-http"
PACKAGE_VERSION="${1:-v0.6.25}"
PACKAGE_URL="https://github.com/awslabs/aws-c-http"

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
    local SOURCE_DIR="/workspace/aws-c-http"

    log_info "Building dependencies..."
    build_dep https://github.com/awslabs/aws-c-common.git      v0.8.5  aws-c-common
    build_dep https://github.com/aws/s2n-tls.git               v1.3.27 s2n-tls
    build_dep https://github.com/awslabs/aws-c-cal.git         v0.5.20 aws-c-cal -DUSE_OPENSSL=ON
    build_dep https://github.com/awslabs/aws-c-io.git          v0.13.10 aws-c-io
    build_dep https://github.com/awslabs/aws-c-compression.git v0.2.16 aws-c-compression

    # The self-signed test cert in tests/resources expired on 2023-09-18, which
    # makes connection_setup_shutdown_tls / connection_customized_alpn* fail
    # with "Certificate has expired". Regenerate it from the shipped key and
    # config (the procedure documented in tests/resources/unittests.readme).
    # It is copied next to the test binary at build time, so it must happen
    # before the aws-c-http build below. Test fixture only, not shipped.
    log_info "Regenerating expired test certificate..."
    (cd "${SOURCE_DIR}/tests/resources" \
        && openssl req -x509 -new -key unittests.key -config unittests.conf \
            -out unittests.crt -days 824 \
        && openssl x509 -in unittests.crt -noout -enddate)

    log_info "Building aws-c-http ${PACKAGE_VERSION}..."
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
    local PAYLOAD_DIR="${SOURCE_DIR}/python_package/aws_c_http"
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/dist"
    mkdir -p "${PAYLOAD_DIR}"

    find "${SOURCE_DIR}/build" -name "libaws-c-http.so*" -exec cp -a {} "${PAYLOAD_DIR}/" \;
    local lib
    for lib in aws-c-common aws-c-compression aws-c-io aws-c-cal s2n; do
        find "${INSTALL_PREFIX}" -name "lib${lib}.so*" -exec cp -a {} "${PAYLOAD_DIR}/" \;
    done

    if ! ls "${PAYLOAD_DIR}"/libaws-c-http.so* >/dev/null 2>&1; then
        log_error "libaws-c-http.so not found in build tree"
        return 1
    fi

    if command -v patchelf >/dev/null 2>&1; then
        find "${PAYLOAD_DIR}" -type f -name "lib*.so*" -exec patchelf --set-rpath '$ORIGIN' {} \;
    fi

    cp "${SCRIPT_DIR}/__init__.py"    "${PAYLOAD_DIR}/__init__.py"
    cp "${SCRIPT_DIR}/setup.py"       "${SOURCE_DIR}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${SOURCE_DIR}/MANIFEST.in"

    export AWS_C_HTTP_VERSION="${PKG_VER}"
    (cd "${SOURCE_DIR}" && python -m build --wheel --no-isolation)

    log_info "Wheel built:"
    ls -lh "${SOURCE_DIR}/dist/"
}

custom_test_command() {
    export LD_LIBRARY_PATH="${INSTALL_PREFIX}/lib64:${INSTALL_PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    log_info "Running ctest..."
    (cd /workspace/aws-c-http/build && ctest --output-on-failure) \
        || { log_error "ctest failed"; return 1; }

    log_info "Running aws-c-http wheel smoke test..."
    (cd /tmp && python -I "${SCRIPT_DIR}/aws_c_http_smoke.py" "${PKG_VER}")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
