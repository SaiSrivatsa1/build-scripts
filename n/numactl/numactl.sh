#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : numactl
# Version       : v2.0.16
# Source repo   : https://github.com/numactl/numactl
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
# PACKAGE_VERSION defaults to v2.0.16, overridable as $1
# =============================================================================
PACKAGE_NAME="numactl"
PACKAGE_VERSION="${1:-v2.0.16}"
PACKAGE_URL="https://github.com/numactl/numactl"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
PROVIDES_ARTIFACT="numactl"
NOARCH="false"
# Build Configuration
LICENSE_SPDX="GPL-2.0-only AND LGPL-2.1-only"

# =============================================================================
# REQUIRED: Dependencies
# curl retrieves the patch when it is not available locally
# System packages needed for building numactl
# =============================================================================
RH_DEP_PKGS="gcc git curl make python3-devel python3-pip autoconf automake libtool"
DEB_DEP_PKGS="git curl gcc make autoconf automake libtool python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git curl gcc make autoconf automake libtool python3-devel python3-pip"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
WHEEL_BUILD_OPTS="."

# =============================================================================
# CALLBACK: pre_packages
# Runs before the distro dependency packages are installed
# =============================================================================
pre_packages() {
    if [[ "$(uname -s)" != "Linux" ]]; then
        echo "numactl requires a Linux kernel and toolchain" >&2
        exit 1
    fi
}

# =============================================================================
# CALLBACK: post_clone
# Applies patch for test/checktopology to ensure CPU count is correctly detected
# across architectures (supporting s390x /proc/cpuinfo format via nproc/getconf)
# and gracefully skip topology checks in containers or environments without
# NUMA nodes in /sys.
# =============================================================================
post_clone() {
    log_info "Applying numactl topology CPU-count patch..."
    local PATCH_FILE="${SCRIPT_DIR}/patches/numactl_v2.0.16.patch"
    local PATCH_URL="https://raw.githubusercontent.com/linux-on-ibm-z/build-scripts/main/n/numactl/patches/numactl_v2.0.16.patch"

    if [[ -f "$PATCH_FILE" ]]; then
        log_info "Applying local patch from ${PATCH_FILE}..."
        git apply "$PATCH_FILE"
    else
        log_info "Fetching patch from ${PATCH_URL}..."
        curl -sSL "$PATCH_URL" | git apply -
    fi
}

# =============================================================================
# CALLBACK: custom_install
# custom_install: Build C library and wrap as Python wheel
# =============================================================================
custom_install() {
    local NUMACTL_ARTIFACT_DIR SOURCE_DIR="${PWD}"
    NUMACTL_ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    pip install --upgrade wheel build setuptools || return $?

    if [[ -f "${NUMACTL_ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Reusing native artifact at ${NUMACTL_ARTIFACT_DIR}"
    else
        # =========================================================================
        # Build and install C library via autogen/configure/make
        # =========================================================================
        log_info "Building numactl via autogen/configure/make..."

        ./autogen.sh || return $?
        ./configure --prefix="${NUMACTL_ARTIFACT_DIR}" --libdir="${NUMACTL_ARTIFACT_DIR}/lib" || return $?
        make -j"$(nproc)" || return $?
        make install || return $?

        cp LICENSE.GPL2 LICENSE.LGPL2.1 "${NUMACTL_ARTIFACT_DIR}/"
        cat LICENSE.GPL2 LICENSE.LGPL2.1 > "${NUMACTL_ARTIFACT_DIR}/LICENSE"

        log_info "numactl installed to ${NUMACTL_ARTIFACT_DIR}"

        # =========================================================================
        # Copy env.sh and generate artifact manifest for downstream consumers
        # =========================================================================
        cp "${SCRIPT_DIR}/env.sh" "${NUMACTL_ARTIFACT_DIR}/env.sh" || return 1

        generate_artifact_manifest "${NUMACTL_ARTIFACT_DIR}" \
            "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
            "${PACKAGE_URL}" "${LICENSE_SPDX}"

    fi

    # =========================================================================
    # Wrap the installed library as a Python wheel
    # =========================================================================
    # Stage the install prefix once, matching numactl/lib/{bin,lib,include}.
    # Clear the generated package so earlier layouts cannot leak into the wheel.
    local PACKAGE_DIR="${SOURCE_DIR}/python_package/numactl"
    rm -rf "${PACKAGE_DIR}" || return $?
    mkdir -p "${PACKAGE_DIR}/lib" || return $?
    cp -aL "${NUMACTL_ARTIFACT_DIR}/." "${PACKAGE_DIR}/lib/" || return $?

    # Licenses are packaged separately; omit artifact metadata and libtool files.
    rm -f "${PACKAGE_DIR}/lib/"{env.sh,manifest.json,LICENSE,LICENSE.GPL2,LICENSE.LGPL2.1} \
        "${PACKAGE_DIR}/lib/lib/"*.la || return $?

    # Copy separate packaging files
    cp "${SCRIPT_DIR}/__init__.py" "${SOURCE_DIR}/python_package/numactl/__init__.py" || return 1
    cp "${SCRIPT_DIR}/setup.py" "${SOURCE_DIR}/setup.py" || return 1
    cp "${SCRIPT_DIR}/MANIFEST.in" "${SOURCE_DIR}/MANIFEST.in" || return 1
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml" || return 1

    if [[ -f "${NUMACTL_ARTIFACT_DIR}/LICENSE.GPL2" ]]; then
        cp "${NUMACTL_ARTIFACT_DIR}/LICENSE.GPL2" "${SOURCE_DIR}/LICENSE.GPL2" || return 1
        cp "${NUMACTL_ARTIFACT_DIR}/LICENSE.LGPL2.1" "${SOURCE_DIR}/LICENSE.LGPL2.1" || return 1
    elif [[ -f "${SCRIPT_DIR}/LICENSE.GPL2" ]]; then
        cp "${SCRIPT_DIR}/LICENSE.GPL2" "${SOURCE_DIR}/LICENSE.GPL2" || return 1
        cp "${SCRIPT_DIR}/LICENSE.LGPL2.1" "${SOURCE_DIR}/LICENSE.LGPL2.1" || return 1
    else
        log_warn "No license files available for wrapper package"
    fi

    # Make the packaged executables find the packaged library after relocation.
    local binary
    for binary in "${SOURCE_DIR}/python_package/numactl/lib/bin/"*; do
        patchelf --set-rpath '$ORIGIN/../lib' "${binary}"
    done

    log_info "Building Python wheel..."
    python -m build --wheel --no-isolation --outdir "${SOURCE_DIR}/dist" "${SOURCE_DIR}"

    # Install the wheel into the environment
    pip install "${SOURCE_DIR}/dist/"*.whl

    log_info "numactl wheel built and installed successfully."
}

# =============================================================================
# CALLBACK: custom_test_command
# custom_test_command: Run upstream numactl test suite via make check
# =============================================================================
custom_test_command() {
    if [[ ! -f Makefile ]]; then
        ./autogen.sh
        ./configure
    fi

    # These tests exercise kernel NUMA APIs; restricted containers can fail.
    log_info "Running upstream numactl tests via make check..."
    make check || {
        local status=$?
        echo "numactl: make check exited ${status}" >&2
        if [[ -f test-suite.log ]]; then
            cat test-suite.log >&2
        fi
        return "${status}"
    }

    # Smoke test Python wrapper import
    python3 -c "import numactl; print('numactl version:', numactl.__version__)" || return 1

    log_info "All numactl tests passed."
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
