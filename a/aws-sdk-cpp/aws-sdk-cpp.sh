#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-sdk-cpp
# Version       : 1.11.916
# Source repo   : https://github.com/awslabs/aws-sdk-cpp
# Tested on     : UBI:9.3
# Language      : C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on the given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - aws-sdk-cpp is the official C++ SDK for AWS. It has no PyPI distribution
#     (pypi.org returns 404), so NOARCH=false: it is built from source and
#     shipped as a native py3-none-<platform> wheel.
#   - The SDK uses CMake's FetchContent / git submodules to pull its aws-c-*
#     dependencies. BUILD_ONLY controls which service clients are compiled;
#     setting it to "core" produces only the minimal libaws-cpp-sdk-core.so
#     plus its aws-c-* runtime libraries.
#   - On s390x (big-endian), aws-lc refuses to configure ("Big Endian is not
#     supported"), so USE_OPENSSL=ON is passed to route TLS through the system
#     OpenSSL libcrypto instead.
#   - custom_install() stages every built lib*.so* from the build tree into
#     python_package/aws_sdk_cpp/, sets RPATH=$ORIGIN via patchelf so the
#     libraries resolve each other from inside the wheel, then builds a
#     py3-none-<platform> wheel with "python -m build --wheel --no-isolation"
#     using the sidecar setup.py / pyproject.toml / MANIFEST.in from this
#     script directory.
#   - custom_test_command() runs the wheel smoke test (aws_sdk_cpp_smoke.py)
#     via pytest so that individual test functions are counted and reported
#     (e.g. "6 passed in Xs"). BUILD_TESTING=OFF because BUILD_ONLY=core
#     registers no CTest tests; the pytest smoke suite covers install, version,
#     path, .so presence, dlopen, and bundled library completeness.
#   - cmake --build is capped at BUILD_JOBS parallel jobs to stay within the
#     8 GB container memory limit; BUILD_TESTING=OFF keeps the default at 4.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="aws-sdk-cpp"
PACKAGE_VERSION="${1:-1.11.916}"
PACKAGE_URL="https://github.com/awslabs/aws-sdk-cpp"

NOARCH="false"

RH_DEP_PKGS="git cmake make gcc gcc-c++ openssl-devel libcurl-devel zlib-devel"
DEB_DEP_PKGS="git cmake make gcc g++ libssl-dev libcurl4-openssl-dev zlib1g-dev"
SLES_DEP_PKGS="git cmake make gcc gcc-c++ libopenssl-devel libcurl-devel zlib-devel"

PKG_VER="${PACKAGE_VERSION#v}"

# Which SDK service clients to build (comma-separated). "core" is the minimum.
BUILD_ONLY="${BUILD_ONLY:-core}"

# Cap parallel compile jobs to avoid OOM (8 GB limit; full nproc peaks ~5 GB).
BUILD_JOBS="${BUILD_JOBS:-4}"

custom_install() {
    local SOURCE_DIR="/workspace/aws-sdk-cpp"
    local BUILD_DIR="${SOURCE_DIR}/build"

    # Clean any stale build directory from a previous run
    rm -rf "${BUILD_DIR}"

    # -------------------------------------------------------------------------
    # 1. Initialise git submodules / FetchContent dependencies
    # -------------------------------------------------------------------------
    log_info "Fetching aws-sdk-cpp submodules..."
    (
        cd "${SOURCE_DIR}"
        git submodule update --init --recursive --depth 1 || \
            git submodule update --init --recursive
    )

    # -------------------------------------------------------------------------
    # 2. Build aws-sdk-cpp
    # -------------------------------------------------------------------------
    log_info "Building aws-sdk-cpp ${PACKAGE_VERSION} (BUILD_ONLY=${BUILD_ONLY})..."
    cmake -S "${SOURCE_DIR}" -B "${BUILD_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON \
        -DBUILD_TESTING=OFF \
        -DBUILD_ONLY="${BUILD_ONLY}" \
        -DUSE_OPENSSL=ON \
        -DENABLE_TESTING=OFF \
        -DAUTORUN_UNIT_TESTS=OFF
    cmake --build "${BUILD_DIR}" --parallel "${BUILD_JOBS}"

    # -------------------------------------------------------------------------
    # 3. Stage .so files into python_package/aws_sdk_cpp/
    # -------------------------------------------------------------------------
    log_info "Staging native .so files for wheel packaging..."
    pip install --upgrade setuptools wheel build

    local PAYLOAD_DIR="${SOURCE_DIR}/python_package/aws_sdk_cpp"
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/dist"
    mkdir -p "${PAYLOAD_DIR}"

    # Collect every shared library from the build tree (SDK + aws-c-* deps)
    find "${BUILD_DIR}" \( -type f -o -type l \) -name "lib*.so*" \
        -not -path "*/tests/*" -not -path "*/CMakeFiles/*" \
        -exec cp -a {} "${PAYLOAD_DIR}/" \;

    if [ ! -e "${PAYLOAD_DIR}/libaws-cpp-sdk-core.so" ]; then
        log_error "libaws-cpp-sdk-core.so not found in build tree"
        return 1
    fi

    # Set RPATH=$ORIGIN so the libraries find each other inside the wheel
    if command -v patchelf >/dev/null 2>&1; then
        find "${PAYLOAD_DIR}" -type f -name "lib*.so*" \
            -exec patchelf --set-rpath '$ORIGIN' {} \;
    else
        log_info "patchelf not found; staged libraries keep their build-tree RPATH"
    fi

    # Copy sidecar packaging files from script directory into source root
    cp "${SCRIPT_DIR}/__init__.py"    "${PAYLOAD_DIR}/__init__.py"
    cp "${SCRIPT_DIR}/setup.py"       "${SOURCE_DIR}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${SOURCE_DIR}/MANIFEST.in"

    # -------------------------------------------------------------------------
    # 4. Build the wheel
    # -------------------------------------------------------------------------
    log_info "Building aws-sdk-cpp wheel..."
    export AWS_SDK_CPP_VERSION="${PKG_VER}"
    (
        cd "${SOURCE_DIR}"
        python -m build --wheel --no-isolation
    )

    log_info "Wheel built:"
    ls -lh "${SOURCE_DIR}/dist/"
}

custom_test_command() {
    log_info "Running aws-sdk-cpp smoke test..."
    (cd /tmp && python "${SCRIPT_DIR}/aws_sdk_cpp_smoke.py" "${PKG_VER}")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
