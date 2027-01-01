#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libopus
# Version       : 1.3.1
# Source repo   : https://archive.mozilla.org/pub/opus/opus-1.3.1.tar.gz
# Tested on     : UBI:9.6
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =========================================================================
# REQUIRED: Package metadata
# =========================================================================
PACKAGE_NAME="libopus"
PACKAGE_VERSION="${1:-1.3.1}"
PACKAGE_URL="https://archive.mozilla.org/pub/opus/opus-1.3.1.tar.gz"

# =========================================================================
# OPTIONAL: Build configuration
# =========================================================================
PROVIDES_ARTIFACT="libopus"
ARTIFACT_VERSION="${PACKAGE_VERSION}"
CLONE_DIR="/workspace/${PACKAGE_NAME}"
LICENSE_SPDX="BSD-3-Clause"

# =========================================================================
# REQUIRED: Dependencies
# =========================================================================
RH_DEP_PKGS="gcc make git curl tar"
DEB_DEP_PKGS="gcc libc6-dev make git curl tar"
SLES_DEP_PKGS="gcc glibc-devel make git curl tar"

# CALLBACK: pre_clone: download tarball and init a git repo for the template
pre_clone() {
    # =========================================================================
    # Download tarball and initialise a git worktree for the build template
    # =========================================================================
    local _archive="${CLONE_DIR}.archive"
    if [[ -s "${_archive}" ]] && ! tar -tf "${_archive}" >/dev/null 2>&1; then
        rm -f "${_archive}"
    fi
    if [[ ! -s "${_archive}" ]]; then
        curl --http1.1 -fSL --retry 2 --retry-all-errors -o "${_archive}" "${PACKAGE_URL}" || return 1
    fi
    rm -rf "${CLONE_DIR}"
    mkdir -p "${CLONE_DIR}"
    tar -xf "${_archive}" --strip-components=1 -C "${CLONE_DIR}" || return 1
    git -C "${CLONE_DIR}" init -q
    git -C "${CLONE_DIR}" add -A
    git -C "${CLONE_DIR}" -c user.email=build@localhost -c user.name=build \
        commit -q -m "${PACKAGE_NAME} ${PACKAGE_VERSION}"
    git -C "${CLONE_DIR}" tag "${PACKAGE_VERSION}"
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix staging source_dir="${PWD}"
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    staging="${source_dir}/wheel_staging"

    mkdir -p "${prefix}" || return 1

    # =========================================================================
    # Build and install the C library via autoconf
    # =========================================================================
    ./configure --prefix="${prefix}" || return 1
    make -j"$(nproc)" || return 1
    make install || return 1

    # =========================================================================
    # Generate artifact metadata for downstream consumers
    # =========================================================================
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # =========================================================================
    # Wrap the installed prefix as a Python wheel
    # =========================================================================
    rm -rf "${staging}"
    mkdir -p "${staging}/${PACKAGE_NAME}" || return 1
    cp -r "${prefix}/." "${staging}/${PACKAGE_NAME}/" || return 1
    rm -f "${staging}/${PACKAGE_NAME}/env.sh" "${staging}/${PACKAGE_NAME}/manifest.json"
    touch "${staging}/${PACKAGE_NAME}/__init__.py"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml" || return 1
    _copy_license "${staging}"
    python -m build --no-isolation --wheel --outdir dist "${staging}" || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    # =========================================================================
    # Run upstream test suite
    # =========================================================================
    make check
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
