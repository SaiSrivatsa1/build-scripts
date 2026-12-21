#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libffi
# Version       : v3.4.4
# Source repo   : https://github.com/libffi/libffi
# Tested on     : UBI 9.6
# Language      : Python
# Script License: MIT
# Maintainer    : Purva
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - Uses GNU autotools (./autogen.sh + ./configure + make), NOT CMake
#   - Pure C library, no Python bindings — tests skipped
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="libffi"
PACKAGE_VERSION="v3.4.4"
PACKAGE_URL="https://github.com/libffi/libffi"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="libffi"

# =============================================================================
# REQUIRED: Dependencies (autotools, not cmake)
# =============================================================================
RH_DEP_PKGS="autoconf automake libtool make gcc gcc-c++ texinfo"
DEB_DEP_PKGS="autoconf automake libtool make gcc g++ texinfo"
SLES_DEP_PKGS="autoconf automake libtool make gcc gcc-c++ texinfo"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="MIT"

# libffi is a pure C library with no Python bindings/packaging in its repo
# (no setup.py or pyproject.toml) — skipping the generic pip-install test step
SKIP_TESTS="true"

# =============================================================================
# custom_install: Build via GNU autotools (no CMakeLists.txt in this repo)
# =============================================================================
custom_install() {
    local ARTIFACT_DIR
    ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${ARTIFACT_DIR}"
        return 0
    fi

    log_info "Building libffi C library via autotools..."

    ./autogen.sh
    ./configure --prefix="${ARTIFACT_DIR}"
    make -j"$(nproc)"
    make install

    mkdir -p "${ARTIFACT_DIR}"

    cat > "${ARTIFACT_DIR}/env.sh" << INNER_EOF
# libffi ${PACKAGE_VERSION} environment
export LIBFFI_PREFIX="${ARTIFACT_DIR}"
export LD_LIBRARY_PATH="${ARTIFACT_DIR}/lib64:${ARTIFACT_DIR}/lib:\${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${ARTIFACT_DIR}/lib64/pkgconfig:${ARTIFACT_DIR}/lib/pkgconfig:\${PKG_CONFIG_PATH:-}"
INNER_EOF

    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    log_info "libffi installed to ${ARTIFACT_DIR}"
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
