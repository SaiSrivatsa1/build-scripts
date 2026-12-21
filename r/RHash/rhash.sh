#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : RHash
# Version       : v1.4.3
# Source repo   : https://github.com/rhash/RHash
# Tested on     : UBI:9.3
# Language      : C
# Script License: MIT License
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - RHash (Recursive Hasher) is a C library for computing and verifying
#     hash sums (MD5, SHA1, SHA256, etc.).
#   - Python bindings are generated via SWIG. SWIG is not available in UBI9
#     repos so SWIG 4.1.1 is built from source into /tmp/swig-install.
#   - The pip package is published as "rhash_rhash" (IBM ecosystem name).
#   - custom_install() builds the RHash C library, generates the SWIG Python
#     extension, and produces a cpXXX-cpXXX-linux_s390x wheel.
#   - custom_test_command() runs the wheel smoke test followed by the upstream
#     pytest suite in bindings/python/.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="RHash"
PACKAGE_VERSION="${1:-v1.4.3}"
PACKAGE_URL="https://github.com/rhash/RHash"

NOARCH="false"

RH_DEP_PKGS="git make gcc gcc-c++ autoconf automake python3-devel"
DEB_DEP_PKGS="git make gcc g++ autoconf automake python3-dev"
SLES_DEP_PKGS="git make gcc gcc-c++ autoconf automake python3-devel"

PKG_VER="${PACKAGE_VERSION#v}"

SWIG_VERSION="4.1.1"
SWIG_PREFIX="/tmp/swig-install"
RHASH_PREFIX="/tmp/rhash-install"

custom_install() {
    local SOURCE_DIR="/workspace/${PACKAGE_NAME}"

    # -------------------------------------------------------------------------
    # 1. Build SWIG from source (not in UBI9 repos)
    # -------------------------------------------------------------------------
    if ! command -v swig &>/dev/null; then
        log_info "Building SWIG ${SWIG_VERSION} from source..."
        cd /tmp
        wget -q "https://github.com/swig/swig/archive/refs/tags/v${SWIG_VERSION}.tar.gz" \
            -O "swig-${SWIG_VERSION}.tar.gz"
        tar -xzf "swig-${SWIG_VERSION}.tar.gz"
        cd "swig-${SWIG_VERSION}"
        ./autogen.sh
        ./configure --prefix="${SWIG_PREFIX}" --without-pcre --quiet
        make -j"$(nproc)"
        make install
    fi
    export PATH="${SWIG_PREFIX}/bin:${PATH}"
    log_info "SWIG: $(swig -version 2>&1 | head -1)"

    # -------------------------------------------------------------------------
    # 2. Build the RHash C library
    # -------------------------------------------------------------------------
    log_info "Building RHash C library ${PACKAGE_VERSION}..."
    cd "${SOURCE_DIR}"
    ./configure --prefix="${RHASH_PREFIX}"
    make -j"$(nproc)"
    make install

    # make install-lib-shared only copies librhash.so.0 (versioned).
    # The linker needs the unversioned librhash.so symlink for -lrhash.
    ln -sf "${RHASH_PREFIX}/lib/librhash.so.0" "${RHASH_PREFIX}/lib/librhash.so"

    export LD_LIBRARY_PATH="${RHASH_PREFIX}/lib:${LD_LIBRARY_PATH:-}"

    # -------------------------------------------------------------------------
    # 3. Build the Python SWIG extension wheel
    # -------------------------------------------------------------------------
    log_info "Building rhash_rhash Python wheel..."
    pip install "setuptools<70" wheel

    local BINDINGS_DIR="${SOURCE_DIR}/bindings/python"

    # Write the SWIG interface file
    cat > "${BINDINGS_DIR}/rhash.i" <<'SWIG_EOF'
%module rhash
%{
#include "../../librhash/rhash.h"
%}
%include "../../librhash/rhash.h"
SWIG_EOF

    # Copy sidecar packaging files from script directory
    cp "${SCRIPT_DIR}/setup.py"       "${BINDINGS_DIR}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${BINDINGS_DIR}/pyproject.toml"

    # Build the wheel directly via setup.py — avoids build-frontend subprocess
    # isolation which loses LD_LIBRARY_PATH / LDFLAGS needed by the linker.
    export RHASH_VERSION="${PKG_VER}"
    export LD_LIBRARY_PATH="${RHASH_PREFIX}/lib:${LD_LIBRARY_PATH:-}"
    export LDFLAGS="-L${RHASH_PREFIX}/lib"
    (
        cd "${BINDINGS_DIR}"
        python setup.py bdist_wheel
    )

    # Copy wheel to SOURCE_DIR/dist/ — the pipeline collects artifacts
    # from /workspace/<PACKAGE>/dist/, not from subdirectories.
    mkdir -p "${SOURCE_DIR}/dist"
    cp "${BINDINGS_DIR}"/dist/*.whl "${SOURCE_DIR}/dist/"

    log_info "Wheel built:"
    ls -lh "${SOURCE_DIR}/dist/"
}

custom_test_command() {
    log_info "Running rhash_rhash wheel smoke test..."
    (cd /tmp && python -I "${SCRIPT_DIR}/rhash_smoke.py" "${PKG_VER}")

    log_info "Running rhash upstream pytest suite..."
    (
        cd "/workspace/${PACKAGE_NAME}/bindings/python"
        export LD_LIBRARY_PATH="${RHASH_PREFIX}/lib:${LD_LIBRARY_PATH:-}"
        pytest --tb=short -q
    )
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
