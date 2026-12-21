#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : zstd
# Version       : v1.5.5
# Source repo   : https://github.com/facebook/zstd
# Tested on     : UBI 9.6
# Language      : Python
# Script License: BSD-3-Clause
# Maintainer    : Purva
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - C library with CMake build under build/cmake (not repo root)
#   - Pure C library, no Python bindings — tests skipped
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="zstd"
PACKAGE_VERSION="v1.5.5"
PACKAGE_URL="https://github.com/facebook/zstd"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="zstd"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ make"
DEB_DEP_PKGS="cmake gcc g++ make"
SLES_DEP_PKGS="cmake gcc gcc-c++ make"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="BSD-3-Clause"

# zstd is a pure C library with no Python bindings/packaging in its repo
# (no setup.py or pyproject.toml) — skipping the generic pip-install test step
SKIP_TESTS="true"

# =============================================================================
# custom_install: Build C library via CMake (build files live in build/cmake)
# =============================================================================
custom_install() {
    local ARTIFACT_DIR
    ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${ARTIFACT_DIR}"
        return 0
    fi

    log_info "Building zstd C library..."

    cd build/cmake

    cmake -S . -B build \
        -DCMAKE_INSTALL_PREFIX="${ARTIFACT_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DZSTD_BUILD_STATIC=ON \
        -DZSTD_BUILD_SHARED=ON \
        -DZSTD_BUILD_PROGRAMS=OFF \
        -DZSTD_BUILD_TESTS=OFF

    cmake --build build -j"$(nproc)"
    cmake --install build

    mkdir -p "${ARTIFACT_DIR}"

    cat > "${ARTIFACT_DIR}/env.sh" << INNER_EOF
# zstd ${PACKAGE_VERSION} environment
export ZSTD_PREFIX="${ARTIFACT_DIR}"
export LD_LIBRARY_PATH="${ARTIFACT_DIR}/lib:\${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${ARTIFACT_DIR}/lib/pkgconfig:\${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${ARTIFACT_DIR}:\${CMAKE_PREFIX_PATH:-}"
INNER_EOF

    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    log_info "zstd installed to ${ARTIFACT_DIR}"
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
