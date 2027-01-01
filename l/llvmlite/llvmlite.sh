#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : llvmlite
# Version       : v0.44.0
# Source repo   : https://github.com/numba/llvmlite
# Tested on     : UBI:9.8
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Sai-Sindhuri-Avulamanda <Sai.Sindhuri.Avulamanda@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
#     15.0.7 is built from source in pre_build() before the wheel is assembled
#
# Notes:
#   - C++ library with Python bindings
#   - Compiled extension makes the wheel architecture-specific
#   - Requires LLVM 15; llvm-toolset-15 is absent from UBI 9 repos so LLVM
#   - Container environment provides: gcc/g++, python, pip
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="llvmlite"
PACKAGE_VERSION="${1:-v0.44.0}"
PACKAGE_URL="https://github.com/numba/llvmlite"

# REQUIRED: Dependencies
RH_DEP_PKGS="cmake libffi-devel ncurses-devel ninja-build zlib-devel"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# OPTIONAL: Build configuration
# LLVM 15 must be built from source; llvm-toolset-15 is not in any UBI 9 repo.
# These are set at the top level so they are visible in all hooks and in the
# build step (pre_build runs in a subshell — exports inside it die on return).
LLVM15_VERSION="15.0.7"
LLVM15_PREFIX="${WORKSPACE:-/workspace}/.deps/llvm15"

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    build_llvm15_from_source || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    # `python -m` puts the CWD first on sys.path; run from outside the checkout
    # so the installed wheel (with libllvmlite.so) is imported, not the source tree.
    ( cd "$(mktemp -d)" && python -m llvmlite.tests )
}

# CALLBACK: build_llvm15_from_source
build_llvm15_from_source() {
    # LLVM 15 is a third-party dependency installed into a prefix, not this
    # package's own build, so a complete prefix is all anything downstream
    # needs -- no build tree and no wheel come from it. Rebuilding it cost a
    # full LLVM compile on every run and for every interpreter in the matrix.
    if "${LLVM15_PREFIX}/bin/llvm-config" --version 2>/dev/null | grep -q '^15\.'; then
        log_info "LLVM $("${LLVM15_PREFIX}/bin/llvm-config" --version) already installed at ${LLVM15_PREFIX}; skipping rebuild"
        return 0
    fi

    local tarball="${WORKSPACE:-/workspace}/.deps/llvm-project-${LLVM15_VERSION}.src.tar.xz"
    local srcdir="${WORKSPACE:-/workspace}/.deps/llvm-project-${LLVM15_VERSION}.src"
    local builddir="${WORKSPACE:-/workspace}/.deps/llvm-project-${LLVM15_VERSION}.build"

    mkdir -p "${WORKSPACE:-/workspace}/.deps"

    if [ ! -f "${tarball}" ]; then
        curl --http1.1 -fSL --retry 5 --retry-all-errors \
            "https://github.com/llvm/llvm-project/releases/download/llvmorg-${LLVM15_VERSION}/llvm-project-${LLVM15_VERSION}.src.tar.xz" \
            -o "${tarball}" || return 1
    fi

    rm -rf "${srcdir}" "${builddir}"
    mkdir -p "${srcdir}" "${builddir}"
    tar -xf "${tarball}" --strip-components=1 -C "${srcdir}" || return 1

    cmake -G Ninja \
        -S "${srcdir}/llvm" \
        -B "${builddir}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="${LLVM15_PREFIX}" \
        -DLLVM_ENABLE_ASSERTIONS=OFF \
        -DLLVM_ENABLE_ZLIB=ON \
        -DLLVM_ENABLE_ZSTD=OFF \
        -DLLVM_ENABLE_TERMINFO=OFF \
        -DLLVM_TARGETS_TO_BUILD="SystemZ;X86" \
        -DLLVM_BUILD_TOOLS=ON \
        -DLLVM_INCLUDE_TESTS=OFF \
        -DLLVM_INCLUDE_EXAMPLES=OFF \
        -DLLVM_INCLUDE_BENCHMARKS=OFF \
        || return 1

    cmake --build "${builddir}" --target install -j"$(nproc)" || return 1
    rm -rf "${srcdir}" "${builddir}"
}

export LLVM_CONFIG="${LLVM15_PREFIX}/bin/llvm-config"
export PATH="${LLVM15_PREFIX}/bin:${PATH}"
export LD_LIBRARY_PATH="${LLVM15_PREFIX}/lib:${LD_LIBRARY_PATH}"

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
