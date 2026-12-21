#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libtiff
# Version       : v4.5.1
# Source repo   : https://gitlab.com/libtiff/libtiff
# Tested on     : UBI 9.6
# Language      : Python
# Script License: libtiff
# Maintainer    : Purva
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - Upstream is hosted on GitLab (not GitHub); tags use the vX.Y.Z format
#   - C library with CMake build at repo root
#   - Enables zlib and JPEG codecs; other optional codecs are disabled
#     explicitly so the build does not depend on what else is installed
#   - Pure C library, no Python bindings — tests skipped
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="libtiff"
PACKAGE_VERSION="v4.5.1"
PACKAGE_URL="https://gitlab.com/libtiff/libtiff"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="libtiff"

# =============================================================================
# REQUIRED: Dependencies (zlib and JPEG codecs)
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ make zlib-devel libjpeg-turbo-devel"
DEB_DEP_PKGS="cmake gcc g++ make zlib1g-dev libjpeg-dev"
SLES_DEP_PKGS="cmake gcc gcc-c++ make zlib-devel libjpeg8-devel"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="libtiff"

# libtiff is a pure C library with no Python bindings/packaging in its repo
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

    log_info "Building libtiff C library..."

    cmake -S . -B build \
        -DCMAKE_INSTALL_PREFIX="${ARTIFACT_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON \
        -Dtiff-tools=OFF \
        -Dtiff-tests=OFF \
        -Dtiff-contrib=OFF \
        -Dtiff-docs=OFF \
        -Dzlib=ON \
        -Djpeg=ON \
        -Djbig=OFF \
        -Dlerc=OFF \
        -Dlzma=OFF \
        -Dwebp=OFF \
        -Dzstd=OFF

    cmake --build build -j"$(nproc)"
    cmake --install build

    mkdir -p "${ARTIFACT_DIR}"

    cat > "${ARTIFACT_DIR}/env.sh" << INNER_EOF
# libtiff ${PACKAGE_VERSION} environment
export LIBTIFF_PREFIX="${ARTIFACT_DIR}"
export LD_LIBRARY_PATH="${ARTIFACT_DIR}/lib64:${ARTIFACT_DIR}/lib:\${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${ARTIFACT_DIR}/lib64/pkgconfig:${ARTIFACT_DIR}/lib/pkgconfig:\${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${ARTIFACT_DIR}:\${CMAKE_PREFIX_PATH:-}"
INNER_EOF

    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    log_info "libtiff installed to ${ARTIFACT_DIR}"
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
