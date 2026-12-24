#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-checksums
# Version       : v0.1.13
# Source repo   : https://github.com/awslabs/aws-checksums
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
#   - aws-checksums is a C library providing cross-platform, hardware
#     accelerated (where available) CRC32 / CRC32C utilities, used by the
#     AWS C SDKs.
#   - This is a pure C library with no PyPI package (pypi.org returns 404), so
#     NOARCH=false: it must be built from source and shipped as a wheel.
#   - custom_install() builds aws-c-common (full install) and aws-checksums
#     (build only, staged from the build tree), then stages the built .so
#     files into python_package/aws_checksums/ and builds the wheel with
#     "python -m build --wheel --no-isolation" using the sidecar
#     setup.py / pyproject.toml / MANIFEST.in from this script directory.
#   - setup.py uses NativeDistribution + NativePayloadWheel (subclassing
#     setuptools/wheel) to produce a py3-none-<platform> wheel, matching the
#     aws-c-common / aws-c-compression / aws-c-sdkutils packaging pattern.
#   - custom_test_command() runs ctest against the already-built tree (and
#     returns non-zero if it fails) and then runs the wheel smoke test
#     (aws_checksums_smoke.py).
#   - v0.1.13 crc_sw.c is not big-endian safe (ctest fails on s390x), so
#     custom_install() rewrites its word loads to byte-swap on big-endian.
#     This is done inline (no sidecar patch file: only the known sidecar
#     files are shipped into /build-scripts in the build container).
#   - aws-c-common is pinned to v0.8.5, matching the aws-c-common wheel already
#     built in this repo (override with AWS_C_COMMON_TAG).
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="aws-checksums"
PACKAGE_VERSION="${1:-v0.1.13}"
PACKAGE_URL="https://github.com/awslabs/aws-checksums"

NOARCH="false"

RH_DEP_PKGS="git cmake make gcc gcc-c++"
DEB_DEP_PKGS="git cmake make gcc g++"
SLES_DEP_PKGS="git cmake make gcc gcc-c++"

INSTALL_PREFIX="/tmp/aws-build"
PKG_VER="${PACKAGE_VERSION#v}"
AWS_C_COMMON_TAG="${AWS_C_COMMON_TAG:-v0.8.5}"

custom_install() {
    local SOURCE_DIR="/workspace/aws-checksums"

    # -------------------------------------------------------------------------
    # 1. Build aws-c-common dependency
    # -------------------------------------------------------------------------
    log_info "Building aws-c-common ${AWS_C_COMMON_TAG} dependency..."
    rm -rf /tmp/aws-c-common
    git clone --depth 1 --branch "${AWS_C_COMMON_TAG}" \
        https://github.com/awslabs/aws-c-common.git /tmp/aws-c-common
    cmake -S /tmp/aws-c-common -B /tmp/aws-c-common/build \
        -DCMAKE_INSTALL_PREFIX="${INSTALL_PREFIX}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON \
        -DBUILD_TESTING=OFF
    cmake --build /tmp/aws-c-common/build --parallel "$(nproc)"
    cmake --install /tmp/aws-c-common/build

    # -------------------------------------------------------------------------
    # 1b. Fix slice-by-N software CRC on big-endian hosts (s390x)
    #     v0.1.13 crc_sw.c reads input as native uint32_t words (*current++),
    #     which yields wrong CRC32/CRC32C values on big-endian. Replace the
    #     loads with a helper that byte-swaps on big-endian (no-op on LE).
    # -------------------------------------------------------------------------
    log_info "Patching crc_sw.c for big-endian safety..."
    python - "${SOURCE_DIR}/source/crc_sw.c" <<'PYEOF'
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
    # 2. Build aws-checksums
    #    (not installed: the .so is staged directly from the build tree)
    # -------------------------------------------------------------------------
    log_info "Building aws-checksums ${PACKAGE_VERSION}..."
    cmake -S "${SOURCE_DIR}" -B "${SOURCE_DIR}/build" \
        -DCMAKE_INSTALL_PREFIX="${INSTALL_PREFIX}" \
        -DCMAKE_PREFIX_PATH="${INSTALL_PREFIX}" \
        -DCMAKE_MODULE_PATH="${INSTALL_PREFIX}/lib64/cmake/aws-c-common/modules" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON \
        -DBUILD_TESTING=ON
    cmake --build "${SOURCE_DIR}/build" --parallel "$(nproc)"

    # -------------------------------------------------------------------------
    # 3. Stage .so files into python_package/aws_checksums/
    # -------------------------------------------------------------------------
    log_info "Staging native .so files for wheel packaging..."
    pip install --upgrade setuptools wheel build

    local PAYLOAD_DIR="${SOURCE_DIR}/python_package/aws_checksums"
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/dist" "${SOURCE_DIR}/build_wheel"
    mkdir -p "${PAYLOAD_DIR}"

    # aws-checksums .so (built but not installed — pick from build tree)
    local SO_SRC
    SO_SRC=$(find "${SOURCE_DIR}/build" -name "libaws-checksums.so*" | head -1)
    if [ -z "${SO_SRC}" ]; then
        log_error "libaws-checksums.so not found in build tree"
        return 1
    fi
    cp -a "${SO_SRC%/*}"/libaws-checksums.so* "${PAYLOAD_DIR}/"

    # aws-c-common .so files (installed into INSTALL_PREFIX)
    cp -a "${INSTALL_PREFIX}/lib64/libaws-c-common.so"* "${PAYLOAD_DIR}/" 2>/dev/null || \
        cp -a "${INSTALL_PREFIX}/lib/libaws-c-common.so"* "${PAYLOAD_DIR}/" 2>/dev/null || true

    # Copy sidecar packaging files from script directory into source root
    cp "${SCRIPT_DIR}/__init__.py"    "${PAYLOAD_DIR}/__init__.py"
    cp "${SCRIPT_DIR}/setup.py"       "${SOURCE_DIR}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${SOURCE_DIR}/MANIFEST.in"

    # -------------------------------------------------------------------------
    # 4. Build the wheel with python -m build (no isolated env — deps already
    #    installed above)
    # -------------------------------------------------------------------------
    log_info "Building aws-checksums wheel..."
    export AWS_CHECKSUMS_VERSION="${PKG_VER}"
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
        cd /workspace/aws-checksums/build
        ctest --output-on-failure
    ) || { log_error "ctest failed"; return 1; }

    log_info "Running aws-checksums wheel smoke test..."
    (cd /tmp && python -I "${SCRIPT_DIR}/aws_checksums_smoke.py" "${PKG_VER}")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
