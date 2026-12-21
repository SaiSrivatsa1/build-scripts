#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : expat
# Version       : v2.6.2 (git tag: R_2_6_2)
# Source repo   : https://github.com/libexpat/libexpat
# Tested on     : UBI 9.6
# Language      : Python
# Script License: MIT
# Maintainer    : Purva
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - C library with CMake build system, source lives in expat/ subdir
#   - libexpat git tags use format R_X_Y_Z, not vX.Y.Z
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="expat"
PACKAGE_VERSION="R_2_6_2"
PACKAGE_URL="https://github.com/libexpat/libexpat"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="expat"

# =============================================================================
# expat is a pure C library with no Python bindings/packaging in its repo
# (no setup.py or pyproject.toml) — skipping the generic pip-install test step
# =============================================================================
SKIP_TESTS="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ make"
DEB_DEP_PKGS="cmake gcc g++ make"
SLES_DEP_PKGS="cmake gcc gcc-c++ make"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="MIT"

# =============================================================================
# custom_install: Build C library via CMake (source is in expat/ subdir)
# =============================================================================
custom_install() {
    local ARTIFACT_DIR
    ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${ARTIFACT_DIR}"
        return 0
    fi

    log_info "Building expat C library..."

    cd expat

    cmake -S . -B build \
        -DCMAKE_INSTALL_PREFIX="${ARTIFACT_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DEXPAT_BUILD_TESTS=OFF \
        -DEXPAT_BUILD_EXAMPLES=OFF \
        -DEXPAT_BUILD_TOOLS=OFF \
        -DEXPAT_SHARED_LIBS=ON

    cmake --build build -j"$(nproc)"
    cmake --install build

    mkdir -p "${ARTIFACT_DIR}"

    cat > "${ARTIFACT_DIR}/env.sh" << INNER_EOF
# expat ${PACKAGE_VERSION} environment
export EXPAT_PREFIX="${ARTIFACT_DIR}"
export LD_LIBRARY_PATH="${ARTIFACT_DIR}/lib:\${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${ARTIFACT_DIR}/lib/pkgconfig:\${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${ARTIFACT_DIR}:\${CMAKE_PREFIX_PATH:-}"
INNER_EOF

    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    log_info "expat installed to ${ARTIFACT_DIR}"
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
