#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : xz
# Version       : v5.6.4
# Source repo   : https://github.com/tukaani-project/xz
# Tested on     : UBI 9.6
# Language      : Python
# Script License: 0BSD / GPLv2+ / LGPLv2.1+ (varies by file, see COPYING)
# Maintainer    : Purva
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - C library with CMake build at repo root (CMake no longer experimental)
#   - Pure C library, no Python bindings — tests skipped
#   - Built after the CVE-2024-3094 backdoor fix (5.6.2+); 5.6.4 is clean
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="xz"
PACKAGE_VERSION="v5.6.4"
PACKAGE_URL="https://github.com/tukaani-project/xz"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="xz"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ make"
DEB_DEP_PKGS="cmake gcc g++ make"
SLES_DEP_PKGS="cmake gcc gcc-c++ make"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="0BSD"

# xz is a pure C library with no Python bindings/packaging in its repo
# (no setup.py or pyproject.toml) — skipping the generic pip-install test step
SKIP_TESTS="true"

# =============================================================================
# custom_install: Build C library via CMake (CMakeLists.txt at repo root)
# =============================================================================
custom_install() {
    local ARTIFACT_DIR
    ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${ARTIFACT_DIR}"
        return 0
    fi

    log_info "Building xz/liblzma C library..."

    cmake -S . -B build \
        -DCMAKE_INSTALL_PREFIX="${ARTIFACT_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON

    cmake --build build -j"$(nproc)"
    cmake --install build

    mkdir -p "${ARTIFACT_DIR}"

    cat > "${ARTIFACT_DIR}/env.sh" << INNER_EOF
# xz ${PACKAGE_VERSION} environment
export XZ_PREFIX="${ARTIFACT_DIR}"
export LD_LIBRARY_PATH="${ARTIFACT_DIR}/lib:\${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${ARTIFACT_DIR}/lib/pkgconfig:\${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${ARTIFACT_DIR}:\${CMAKE_PREFIX_PATH:-}"
INNER_EOF

    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    log_info "xz installed to ${ARTIFACT_DIR}"
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
