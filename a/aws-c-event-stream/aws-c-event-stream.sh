#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : aws-c-event-stream
# Version       : v0.2.15
# Source repo   : https://github.com/awslabs/aws-c-event-stream
# Tested on     : UBI:9.8
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Purva Kale <purva.kale1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - aws-c-event-stream is a C99 library implementing the AWS event-stream
#     message encoding/decoding and RPC framing. It has no PyPI package, so
#     NOARCH=false: it is built from source and shipped as a wheel.
#   - Upstream requires aws-c-io, aws-c-common and aws-checksums. aws-c-io in
#     turn requires aws-c-cal and (on Linux) s2n-tls. custom_install() builds
#     the whole chain from source into /tmp/aws-build, in this order:
#       aws-c-common -> aws-checksums -> aws-c-cal -> s2n-tls -> aws-c-io
#     and then builds aws-c-event-stream (with tests) against it.
#   - aws-c-cal v0.5.20 needs the s390x big-endian DER decoder fix
#     (patches/0001-fix-der-parser-big-endian.patch), applied to the dependency
#     clone with "git apply" after a "--check".
#   - aws-checksums v0.1.13 computes CRC32/CRC32C incorrectly on big-endian
#     hosts (its software slice-by-N code loads 32-bit words natively); the
#     fix landed upstream in v0.2.1 (awslabs/aws-checksums#97) but that release
#     needs a newer aws-c-common. patches/0002-aws-checksums-crc-big-endian.patch
#     backports just the crc_sw.c byte swaps onto v0.1.13. Event-stream message
#     parsing depends on these CRCs.
#   - The installed shared objects (event-stream plus its runtime
#     dependencies) are staged into python_package/aws_c_event_stream/ and
#     wrapped as a py3-none-<platform> wheel with the sidecar setup.py /
#     pyproject.toml / MANIFEST.in, following the aws-c-cal pattern.
#   - Dependency tags are pinned below and can be overridden with the
#     environment variables of the same name. aws-c-common v0.8.5 matches the
#     other AWS wheels in this repo.
#   - custom_test_command() runs ctest, then a wheel smoke test that loads the
#     bundled library with ctypes with /tmp/aws-build hidden and
#     LD_LIBRARY_PATH cleared, so the wheel must resolve its own libraries.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="aws-c-event-stream"
PACKAGE_VERSION="${1:-v0.2.15}"
PACKAGE_URL="https://github.com/awslabs/aws-c-event-stream"

NOARCH="false"

RH_DEP_PKGS="git cmake make gcc gcc-c++ openssl-devel"
DEB_DEP_PKGS="git cmake make gcc g++ libssl-dev"
SLES_DEP_PKGS="git cmake make gcc gcc-c++ libopenssl-devel"

INSTALL_PREFIX="/tmp/aws-build"
PKG_VER="${PACKAGE_VERSION#v}"

AWS_C_COMMON_TAG="${AWS_C_COMMON_TAG:-v0.8.5}"
AWS_CHECKSUMS_TAG="${AWS_CHECKSUMS_TAG:-v0.1.13}"
AWS_C_CAL_TAG="${AWS_C_CAL_TAG:-v0.5.20}"
S2N_TLS_TAG="${S2N_TLS_TAG:-v1.3.27}"
AWS_C_IO_TAG="${AWS_C_IO_TAG:-v0.13.4}"

# CMake arguments shared by every build in the chain. CMAKE_INSTALL_RPATH makes
# the installed libraries find their siblings next to them ($ORIGIN) so the
# wheel is self-contained.
COMMON_CMAKE_ARGS=(
    "-DCMAKE_INSTALL_PREFIX=${INSTALL_PREFIX}"
    "-DCMAKE_PREFIX_PATH=${INSTALL_PREFIX}"
    "-DCMAKE_MODULE_PATH=${INSTALL_PREFIX}/lib64/cmake/aws-c-common/modules"
    "-DCMAKE_BUILD_TYPE=Release"
    "-DBUILD_SHARED_LIBS=ON"
    "-DCMAKE_INSTALL_RPATH=\$ORIGIN"
)

# build_aws_dep NAME REPO_URL TAG PATCH_FILE [extra cmake args...]
#   Clone REPO_URL at TAG, optionally apply PATCH_FILE, then build and install
#   into INSTALL_PREFIX. Tests of dependencies are not built.
build_aws_dep() {
    local name="$1" repo="$2" tag="$3" patch="$4"
    shift 4
    local src="/tmp/${name}-src"

    log_info "Building ${name} ${tag}..."
    rm -rf "${src}"
    git clone --depth 1 --branch "${tag}" "${repo}" "${src}"

    if [ -n "${patch}" ]; then
        if [ ! -f "${patch}" ]; then
            log_error "Patch not found: ${patch}"
            return 1
        fi
        git -C "${src}" apply --check "${patch}" || {
            log_error "Patch does not apply cleanly to ${name}: ${patch}"
            return 1
        }
        git -C "${src}" apply "${patch}" || {
            log_error "Failed to apply patch to ${name}: ${patch}"
            return 1
        }
        log_info "Applied ${patch##*/} to ${name}"
    fi

    cmake -S "${src}" -B "${src}/build" "${COMMON_CMAKE_ARGS[@]}" -DBUILD_TESTING=OFF "$@"
    cmake --build "${src}/build" --parallel "$(nproc)"
    cmake --install "${src}/build"
}

custom_install() {
    local SOURCE_DIR="/workspace/aws-c-event-stream"

    # -------------------------------------------------------------------------
    # 1. Dependency chain
    # -------------------------------------------------------------------------
    build_aws_dep aws-c-common https://github.com/awslabs/aws-c-common.git "${AWS_C_COMMON_TAG}" ""
    build_aws_dep aws-checksums https://github.com/awslabs/aws-checksums.git "${AWS_CHECKSUMS_TAG}" \
        "${SCRIPT_DIR}/patches/0002-aws-checksums-crc-big-endian.patch"
    build_aws_dep aws-c-cal https://github.com/awslabs/aws-c-cal.git "${AWS_C_CAL_TAG}" \
        "${SCRIPT_DIR}/patches/0001-fix-der-parser-big-endian.patch"
    build_aws_dep s2n-tls https://github.com/aws/s2n-tls.git "${S2N_TLS_TAG}" ""
    build_aws_dep aws-c-io https://github.com/awslabs/aws-c-io.git "${AWS_C_IO_TAG}" ""

    # -------------------------------------------------------------------------
    # 2. Build and install aws-c-event-stream (tests enabled)
    # -------------------------------------------------------------------------
    # Apply s390x big-endian event-stream header enum fix.
    local EVENT_STREAM_PATCH="${SCRIPT_DIR}/patches/0003-fix-event-stream-header-enum-big-endian.patch"
    if [ ! -f "${EVENT_STREAM_PATCH}" ]; then
        log_error "Event-stream patch not found: ${EVENT_STREAM_PATCH}"
        return 1
    fi
    git -C "${SOURCE_DIR}" apply --check "${EVENT_STREAM_PATCH}" || {
        log_error "Event-stream big-endian patch does not apply"
        return 1
    }
    git -C "${SOURCE_DIR}" apply "${EVENT_STREAM_PATCH}" || {
        log_error "Failed to apply event-stream big-endian patch"
        return 1
    }
    log_info "Applied 0003-fix-event-stream-header-enum-big-endian.patch"

    log_info "Building aws-c-event-stream ${PACKAGE_VERSION}..."
    cmake -S "${SOURCE_DIR}" -B "${SOURCE_DIR}/build" \
        "${COMMON_CMAKE_ARGS[@]}" \
        -DBUILD_TESTING=ON
    cmake --build "${SOURCE_DIR}/build" --parallel "$(nproc)"
    cmake --install "${SOURCE_DIR}/build"

    # -------------------------------------------------------------------------
    # 3. Stage the installed .so files into python_package/aws_c_event_stream/
    # -------------------------------------------------------------------------
    log_info "Staging native .so files for wheel packaging..."
    pip install --upgrade setuptools wheel build

    local PAYLOAD_DIR="${SOURCE_DIR}/python_package/aws_c_event_stream"
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/dist" "${SOURCE_DIR}/build_wheel"
    mkdir -p "${PAYLOAD_DIR}"

    local d
    for d in "${INSTALL_PREFIX}/lib64" "${INSTALL_PREFIX}/lib"; do
        [ -d "${d}" ] || continue
        cp -a "${d}"/libaws-*.so* "${d}"/libs2n.so* "${PAYLOAD_DIR}/" 2>/dev/null || true
    done

    local lib
    for lib in libaws-c-event-stream libaws-c-io libaws-c-cal libaws-c-common libaws-checksums libs2n; do
        if ! ls "${PAYLOAD_DIR}/${lib}".so* > /dev/null 2>&1; then
            log_error "${lib}.so* is missing from the wheel payload"
            return 1
        fi
    done

    # Sidecar packaging files from the script directory
    cp "${SCRIPT_DIR}/__init__.py"    "${PAYLOAD_DIR}/__init__.py"
    cp "${SCRIPT_DIR}/setup.py"       "${SOURCE_DIR}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${SOURCE_DIR}/MANIFEST.in"

    # -------------------------------------------------------------------------
    # 4. Build the wheel (no isolated env, build deps installed above)
    # -------------------------------------------------------------------------
    log_info "Building aws-c-event-stream wheel..."
    export AWS_C_EVENT_STREAM_VERSION="${PKG_VER}"
    (
        cd "${SOURCE_DIR}"
        python -m build --wheel --no-isolation
    )
    ls "${SOURCE_DIR}"/dist/*.whl > /dev/null \
        || { echo "ERROR: wheel build produced no .whl" >&2; exit 1; }

    log_info "Wheel built:"
    ls -lh "${SOURCE_DIR}/dist/"
}

custom_test_command() {
    log_info "Running ctest..."
    export LD_LIBRARY_PATH="${INSTALL_PREFIX}/lib64:${INSTALL_PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
    (
        cd /workspace/aws-c-event-stream/build
        ctest --output-on-failure
    ) || {
        log_error "ctest failed"
        return 1
    }

    # Smoke test the installed wheel with the build prefix hidden and
    # LD_LIBRARY_PATH cleared, so the bundled libraries must load on their own.
    log_info "Running aws-c-event-stream wheel smoke test..."
    local rc=0
    mv "${INSTALL_PREFIX}" "${INSTALL_PREFIX}.hidden"
    (cd /tmp && env -u LD_LIBRARY_PATH python -I "${SCRIPT_DIR}/aws_c_event_stream_smoke.py" "${PKG_VER}") || rc=$?
    mv "${INSTALL_PREFIX}.hidden" "${INSTALL_PREFIX}"
    if [ "${rc}" -ne 0 ]; then
        log_error "wheel smoke test failed"
        return 1
    fi
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
