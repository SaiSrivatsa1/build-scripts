#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : freetype
# Version       : 2.13.3
# Source repo   : https://github.com/freetype/freetype
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to 2.13.3, overridable as $1
# =============================================================================
PACKAGE_NAME="freetype"
# The non-root build entrypoint can start in the read-only /usr/src directory.
CLONE_DIR="/workspace/${PACKAGE_NAME}"
PACKAGE_VERSION="${1:-2.13.3}"
# Dotted version (2.13.3), used for artifact naming
FREETYPE_VERSION="${PACKAGE_VERSION#VER-}"
FREETYPE_VERSION="${FREETYPE_VERSION//-/.}"
# Upstream git tags are VER-<major>-<minor>-<patch> (e.g. VER-2-13-3)
PACKAGE_VERSION="VER-${FREETYPE_VERSION//./-}"
PACKAGE_URL="https://github.com/freetype/freetype"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PROVIDES_ARTIFACT="freetype"
LICENSE_SPDX="FTL OR GPL-2.0-or-later"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building freetype
# =============================================================================
RH_DEP_PKGS="gcc git make python3-devel python3-pip brotli-devel bzip2-devel libpng-devel meson ninja-build zlib-devel"
DEB_DEP_PKGS="meson ninja-build gcc make git python3-dev python3-pip python3-venv libpng-dev zlib1g-dev libbz2-dev libbrotli-dev"
SLES_DEP_PKGS="meson ninja gcc make git python3-devel python3-pip libpng-devel zlib-devel libbz2-devel brotli-devel"

# =============================================================================
# CALLBACK: custom_install
# custom_install: Build C library via meson and wrap as Python wheel
# =============================================================================
custom_install() {
    local FREETYPE_ARTIFACT_DIR SOURCE_DIR="${PWD}"
    FREETYPE_ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${FREETYPE_VERSION}")"

    # =========================================================================
    # Build and install C library via meson
    # =========================================================================
    log_info "Building freetype via meson..."
    local BUILD_DIR="${SOURCE_DIR}/build"
    rm -rf "${BUILD_DIR}"
    mkdir -p "${FREETYPE_ARTIFACT_DIR}"

    meson setup "${BUILD_DIR}" \
        -Dtests=enabled \
        --prefix="${FREETYPE_ARTIFACT_DIR}" || return 1

    meson compile -C "${BUILD_DIR}" || return 1
    meson install -C "${BUILD_DIR}" || return 1

    log_info "freetype installed to ${FREETYPE_ARTIFACT_DIR}"

    # =========================================================================
    # Copy env.sh and generate artifact manifest for downstream consumers
    # =========================================================================
    cp "${SCRIPT_DIR}/env.sh" "${FREETYPE_ARTIFACT_DIR}/env.sh" || return 1

    generate_artifact_manifest "${FREETYPE_ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${FREETYPE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # =========================================================================
    # Wrap the installed library as a Python wheel
    # =========================================================================
    mkdir -p "${SOURCE_DIR}/python_package/freetype"
    cp -aL "${FREETYPE_ARTIFACT_DIR}/." "${SOURCE_DIR}/python_package/freetype/" || return 1

    # Remove artifact metadata files from wheel payload
    rm -f "${SOURCE_DIR}/python_package/freetype/env.sh" "${SOURCE_DIR}/python_package/freetype/manifest.json"

    # Copy packaging files
    cp "${SCRIPT_DIR}/__init__.py" "${SOURCE_DIR}/python_package/freetype/__init__.py" || return 1
    cp "${SCRIPT_DIR}/setup.py" "${SOURCE_DIR}/setup.py" || return 1
    cp "${SCRIPT_DIR}/MANIFEST.in" "${SOURCE_DIR}/MANIFEST.in" || return 1
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml" || return 1

    if [[ -f "${SOURCE_DIR}/LICENSE.TXT" ]]; then
        cp "${SOURCE_DIR}/LICENSE.TXT" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    elif [[ -f "${SOURCE_DIR}/docs/LICENSE.TXT" ]]; then
        cp "${SOURCE_DIR}/docs/LICENSE.TXT" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    elif [[ -f "${FREETYPE_ARTIFACT_DIR}/LICENSE" ]]; then
        cp "${FREETYPE_ARTIFACT_DIR}/LICENSE" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    elif [[ -f "${SCRIPT_DIR}/LICENSE" ]]; then
        cp "${SCRIPT_DIR}/LICENSE" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    else
        log_warn "No license file available for wrapper package"
    fi

    log_info "Building Python wheel..."
    python -m build --wheel --no-isolation --outdir "${SOURCE_DIR}/dist" "${SOURCE_DIR}"

    # Install the wheel into the environment
    pip install "${SOURCE_DIR}/dist/"*.whl

    log_info "freetype wheel built and installed successfully."
}

# =============================================================================
# CALLBACK: custom_test_command
# custom_test_command: Run upstream freetype test suite via meson test
# =============================================================================
custom_test_command() {
    # Upstream does not include regression fonts in the git checkout.
    # Its downloader verifies the font digest before installing tests/data.
    log_info "Preparing upstream freetype test fonts..."
    python3 -m pip install requests || return 1
    python3 tests/scripts/download-test-fonts.py || return 1

    log_info "Running upstream freetype tests via meson test..."
    meson test -C "${PWD}/build" --print-errorlogs || return 1

    # Smoke test Python wrapper import
    python3 -c "import freetype; print('freetype version:', freetype.__version__)" || return 1

    log_info "All freetype tests passed."
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
