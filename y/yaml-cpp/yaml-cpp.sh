#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : yaml-cpp
# Version       : yaml-cpp-0.8.0 (git tag: bare "0.8.0", not "yaml-cpp-0.8.0" — tag prefix was dropped starting around 0.8.0)
# Source repo   : https://github.com/jbeder/yaml-cpp
# Tested on     : UBI 9.6
# Language      : Python
# Script License: MIT
# Maintainer    : Purva
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - C++ library with CMake build at repo root
#   - yaml-cpp's git tags use format "yaml-cpp-X.Y.Z", not "vX.Y.Z"
#   - Uses YAML_BUILD_SHARED_LIBS option, not the generic BUILD_SHARED_LIBS
#   - Pure C++ library, no Python bindings — tests skipped
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="yaml-cpp"
PACKAGE_VERSION="0.8.0"
PACKAGE_URL="https://github.com/jbeder/yaml-cpp"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="yaml-cpp"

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

# yaml-cpp is a pure C++ library with no Python bindings/packaging in its repo
# (no setup.py or pyproject.toml) — skipping the generic pip-install test step
SKIP_TESTS="true"

# =============================================================================
# custom_install: Build C++ library via CMake (CMakeLists.txt at repo root)
# =============================================================================
custom_install() {
    local ARTIFACT_DIR
    ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${ARTIFACT_DIR}"
        return 0
    fi

    log_info "Building yaml-cpp C++ library..."

    cmake -S . -B build \
        -DCMAKE_INSTALL_PREFIX="${ARTIFACT_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DYAML_BUILD_SHARED_LIBS=ON \
        -DYAML_CPP_BUILD_TESTS=OFF \
        -DYAML_CPP_BUILD_TOOLS=OFF

    cmake --build build -j"$(nproc)"
    cmake --install build

    mkdir -p "${ARTIFACT_DIR}"

    cat > "${ARTIFACT_DIR}/env.sh" << INNER_EOF
# yaml-cpp ${PACKAGE_VERSION} environment
export YAMLCPP_PREFIX="${ARTIFACT_DIR}"
export LD_LIBRARY_PATH="${ARTIFACT_DIR}/lib:\${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${ARTIFACT_DIR}/lib/pkgconfig:\${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${ARTIFACT_DIR}:\${CMAKE_PREFIX_PATH:-}"
INNER_EOF

    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    log_info "yaml-cpp installed to ${ARTIFACT_DIR}"
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
