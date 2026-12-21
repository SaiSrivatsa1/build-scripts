#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-c-compression
# Version       : v1.0.0
# Source repo   : https://github.com/awslabs/aws-c-compression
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
#   - aws-c-compression is a C99 library providing huffman encoding/decoding.
#   - This is a pure C library with no PyPI package.
#   - custom_install() builds aws-c-common (full install) and aws-c-compression
#     (build only — CMakeLists.txt has a hardcoded DESTINATION
#     /aws-c-compression/cmake/shared that requires root), then stages the
#     built .so files into python_package/aws_c_compression/ and builds the
#     wheel with "python -m build --wheel --no-isolation" using the sidecar
#     setup.py / pyproject.toml / MANIFEST.in from this script directory.
#   - setup.py uses NativeDistribution + NativePayloadWheel (subclassing
#     setuptools/wheel) to produce a py3-none-<platform> wheel, matching the
#     fontconfig packaging pattern.
#   - custom_test_command() runs ctest against the already-built tree and then
#     runs the wheel smoke test (aws_c_compression_smoke.py).
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="aws-c-compression"
PACKAGE_VERSION="${1:-v1.0.0}"
PACKAGE_URL="https://github.com/awslabs/aws-c-compression"

NOARCH="false"

RH_DEP_PKGS="git cmake make gcc gcc-c++"
DEB_DEP_PKGS="git cmake make gcc g++"
SLES_DEP_PKGS="git cmake make gcc gcc-c++"

INSTALL_PREFIX="/tmp/aws-build"
PKG_VER="${PACKAGE_VERSION#v}"

custom_install() {
    local SOURCE_DIR="/workspace/aws-c-compression"

    # -------------------------------------------------------------------------
    # 1. Build aws-c-common dependency
    # -------------------------------------------------------------------------
    log_info "Building aws-c-common dependency..."
    git clone --depth 1 --branch main \
        https://github.com/awslabs/aws-c-common.git /tmp/aws-c-common
    cmake -S /tmp/aws-c-common -B /tmp/aws-c-common/build \
        -DCMAKE_INSTALL_PREFIX="${INSTALL_PREFIX}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON
    cmake --build /tmp/aws-c-common/build --parallel "$(nproc)"
    cmake --install /tmp/aws-c-common/build

    # -------------------------------------------------------------------------
    # 2. Build aws-c-compression
    # (do not cmake --install: CMakeLists.txt hardcodes DESTINATION
    #  /aws-c-compression/cmake/shared which requires root)
    # -------------------------------------------------------------------------
    log_info "Building aws-c-compression..."
    cmake -S "${SOURCE_DIR}" -B "${SOURCE_DIR}/build" \
        -DCMAKE_INSTALL_PREFIX="${INSTALL_PREFIX}" \
        -DCMAKE_PREFIX_PATH="${INSTALL_PREFIX}" \
        -DCMAKE_MODULE_PATH="${INSTALL_PREFIX}/lib64/cmake/aws-c-common/modules" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON
    cmake --build "${SOURCE_DIR}/build" --parallel "$(nproc)"

    # -------------------------------------------------------------------------
    # 3. Stage .so files into python_package/aws_c_compression/
    # -------------------------------------------------------------------------
    log_info "Staging native .so files for wheel packaging..."
    pip install --upgrade setuptools wheel build

    local PAYLOAD_DIR="${SOURCE_DIR}/python_package/aws_c_compression"
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/dist" "${SOURCE_DIR}/build_wheel"
    mkdir -p "${PAYLOAD_DIR}"

    # aws-c-compression .so (built but not installed — pick from build tree)
    local SO_SRC
    SO_SRC=$(find "${SOURCE_DIR}/build" -name "libaws-c-compression.so" | head -1)
    cp "${SO_SRC}" "${PAYLOAD_DIR}/"

    # aws-c-common .so files (installed into INSTALL_PREFIX)
    cp "${INSTALL_PREFIX}/lib64/libaws-c-common.so"* "${PAYLOAD_DIR}/" 2>/dev/null || \
        cp "${INSTALL_PREFIX}/lib/libaws-c-common.so"* "${PAYLOAD_DIR}/" 2>/dev/null || true

    # Copy sidecar packaging files from script directory into source root
    cp "${SCRIPT_DIR}/__init__.py"    "${PAYLOAD_DIR}/__init__.py"
    cp "${SCRIPT_DIR}/setup.py"       "${SOURCE_DIR}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${SOURCE_DIR}/MANIFEST.in"

    # -------------------------------------------------------------------------
    # 4. Build the wheel with python -m build (no isolated env — deps already
    #    installed above)
    # -------------------------------------------------------------------------
    log_info "Building aws-c-compression wheel..."
    export AWS_C_COMPRESSION_VERSION="${PKG_VER}"
    (
        cd "${SOURCE_DIR}"
        python -m build --wheel --no-isolation
    )

    log_info "Wheel built:"
    ls -lh "${SOURCE_DIR}/dist/"
}

custom_test_command() {
    log_info "Running ctest..."
    export LD_LIBRARY_PATH="${INSTALL_PREFIX}/lib64:${INSTALL_PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    (
        cd /workspace/aws-c-compression/build
        ctest --output-on-failure
    )

    log_info "Running aws-c-compression wheel smoke test..."
    (cd /tmp && python -I "${SCRIPT_DIR}/aws_c_compression_smoke.py" "${PKG_VER}")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
