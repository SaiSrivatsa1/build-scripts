#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-crt-cpp
# Version       : v0.18.16
# Source repo   : https://github.com/awslabs/aws-crt-cpp
# Tested on     : UBI:9.3
# Language      : C++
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
#   - aws-crt-cpp is a C++ wrapper around the aws-c-* libraries (AWS Common
#     Runtime). It has no PyPI package (pypi.org returns 404), so
#     NOARCH=false: it is built from source and shipped as a wheel.
#   - The aws-c-* libraries are git submodules under crt/ and are built in-tree
#     by aws-crt-cpp's own CMake (BUILD_DEPS=ON, the default), as shared libs.
#   - TLS: the pinned aws-lc (1.3.0) refuses to configure on big-endian
#     ("Big Endian is not supported"), so USE_OPENSSL=ON is used: aws-c-cal and
#     s2n link the system OpenSSL libcrypto. aws-lc is therefore not needed and
#     its submodule is not fetched.
#   - crt/aws-checksums (v0.1.13) reads input as native 32-bit words, giving
#     wrong CRC32/CRC32C on big-endian (s390x). custom_install() patches
#     crc_sw.c inline (no sidecar patch file: only the known sidecar files are
#     shipped into /build-scripts in the build container).
#   - custom_install() stages every built lib*.so* into
#     python_package/aws_crt_cpp/, sets RPATH=$ORIGIN so they resolve each
#     other, and builds a py3-none-<platform> wheel with
#     "python -m build --wheel --no-isolation" using the sidecar
#     setup.py / pyproject.toml / MANIFEST.in from this script directory.
#   - custom_test_command() runs ctest (returns non-zero on failure) and then
#     the wheel smoke test (aws_crt_cpp_smoke.py), which dlopen()s the library.
#   - Tests needing external services (S3/CloudFront downloads, AWS IoT with
#     /tmp/certificate.pem, EC2 IMDS, credential endpoints) cannot pass in a
#     build container and are excluded via CTEST_EXCLUDE (override with the
#     CTEST_EXCLUDE env var).
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="aws-crt-cpp"
PACKAGE_VERSION="${1:-v0.18.16}"
PACKAGE_URL="https://github.com/awslabs/aws-crt-cpp"

NOARCH="false"

RH_DEP_PKGS="git cmake make gcc gcc-c++ openssl-devel"
DEB_DEP_PKGS="git cmake make gcc g++ libssl-dev"
SLES_DEP_PKGS="git cmake make gcc gcc-c++ libopenssl-devel"

PKG_VER="${PACKAGE_VERSION#v}"

# Tests that need the network / AWS credentials / an IoT endpoint (see Notes).
CTEST_EXCLUDE="${CTEST_EXCLUDE:-IotPublishSubscribe|HttpDownload|HttpStreamUnActivated|HttpClientConnectionManager|HttpClientConnectionWithPendingAcquisitions|TestProviderDefaultChain|TestProviderImds}"

custom_install() {
    local SOURCE_DIR="/workspace/aws-crt-cpp"
    local BUILD_DIR="${SOURCE_DIR}/build"

    # -------------------------------------------------------------------------
    # 1. Fetch the CRT submodules (aws-lc is not needed: USE_OPENSSL=ON)
    # -------------------------------------------------------------------------
    log_info "Fetching aws-crt-cpp submodules..."
    (
        cd "${SOURCE_DIR}"
        for sm in aws-c-common aws-c-io aws-c-compression aws-c-cal aws-c-auth \
                  aws-c-http aws-c-mqtt s2n aws-checksums aws-c-event-stream \
                  aws-c-s3 aws-c-sdkutils; do
            git submodule update --init --depth 1 "crt/${sm}" || \
                git submodule update --init "crt/${sm}"
        done
    )

    # -------------------------------------------------------------------------
    # 2. Fix slice-by-N software CRC on big-endian hosts (s390x)
    #    crt/aws-checksums/source/crc_sw.c reads input as native uint32_t words
    #    (*current++), which yields wrong CRC32/CRC32C values on big-endian.
    #    Replace the loads with a helper that byte-swaps on big-endian (no-op
    #    on little-endian).
    # -------------------------------------------------------------------------
    log_info "Patching crt/aws-checksums/source/crc_sw.c for big-endian safety..."
    python - "${SOURCE_DIR}/crt/aws-checksums/source/crc_sw.c" <<'PYEOF'
import sys

path = sys.argv[1]
src = open(path).read()

if "s_load_le32" in src:
    print("crc_sw.c already patched")
    sys.exit(0)

helper = """#include <stddef.h>

/* Slice-by-N reads input as little-endian 32-bit words; byte-swap on big-endian hosts (e.g. s390x). */
static inline uint32_t s_load_le32(const uint32_t *p) {
    uint32_t v = *p;
#if defined(__BYTE_ORDER__) && __BYTE_ORDER__ == __ORDER_BIG_ENDIAN__
    v = __builtin_bswap32(v);
#endif
    return v;
}
"""
assert src.count("#include <stddef.h>\n") == 1, "include anchor not found"
src = src.replace("#include <stddef.h>\n", helper, 1)

n = src.count("*current++")
assert n == 7, f"expected 7 word loads in crc_sw.c, found {n}"
src = src.replace("*current++", "s_load_le32(current++)")

open(path, "w").write(src)
print(f"patched {n} loads in crc_sw.c")
PYEOF

    # -------------------------------------------------------------------------
    # 3. Build aws-crt-cpp and all in-tree aws-c-* dependencies (shared libs)
    # -------------------------------------------------------------------------
    log_info "Building aws-crt-cpp ${PACKAGE_VERSION}..."
    cmake -S "${SOURCE_DIR}" -B "${BUILD_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON \
        -DBUILD_TESTING=ON \
        -DUSE_OPENSSL=ON
    cmake --build "${BUILD_DIR}" --parallel "$(nproc)"

    # -------------------------------------------------------------------------
    # 4. Stage .so files into python_package/aws_crt_cpp/
    # -------------------------------------------------------------------------
    log_info "Staging native .so files for wheel packaging..."
    pip install --upgrade setuptools wheel build

    local PAYLOAD_DIR="${SOURCE_DIR}/python_package/aws_crt_cpp"
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/dist" "${SOURCE_DIR}/build_wheel"
    mkdir -p "${PAYLOAD_DIR}"

    # Every shared library produced by the in-tree build (aws-crt-cpp, aws-c-*,
    # aws-checksums, s2n), keeping the soname symlinks.
    find "${BUILD_DIR}" \( -type f -o -type l \) -name "lib*.so*" \
        -not -path "*/tests/*" -not -path "*/CMakeFiles/*" \
        -exec cp -a {} "${PAYLOAD_DIR}/" \;

    if [ ! -e "${PAYLOAD_DIR}/libaws-crt-cpp.so" ]; then
        log_error "libaws-crt-cpp.so not found in build tree"
        return 1
    fi

    # Let the staged libraries find each other from inside the wheel.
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
    # 5. Build the wheel with python -m build (no isolated env — deps already
    #    installed above)
    # -------------------------------------------------------------------------
    log_info "Building aws-crt-cpp wheel..."
    export AWS_CRT_CPP_VERSION="${PKG_VER}"
    (
        cd "${SOURCE_DIR}"
        python -m build --wheel --no-isolation
    )

    log_info "Wheel built:"
    ls -lh "${SOURCE_DIR}/dist/"
}

custom_test_command() {
    log_info "Running ctest..."
    (
        cd /workspace/aws-crt-cpp/build
        ctest --output-on-failure -E "${CTEST_EXCLUDE}"
    ) || { log_error "ctest failed"; return 1; }

    log_info "Running aws-crt-cpp wheel smoke test..."
    (cd /tmp && python -I "${SCRIPT_DIR}/aws_crt_cpp_smoke.py" "${PKG_VER}")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
