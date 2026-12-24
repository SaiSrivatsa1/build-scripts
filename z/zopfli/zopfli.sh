#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : zopfli
# Version       : zopfli-1.0.3
# Source repo   : https://github.com/google/zopfli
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

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to zopfli-1.0.3, overridable as $1
# =============================================================================
PACKAGE_NAME="zopfli"
PACKAGE_VERSION="${1:-zopfli-1.0.3}"
PACKAGE_URL="https://github.com/google/zopfli"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PROVIDES_ARTIFACT="zopfli"
ARTIFACT_VERSION="${PACKAGE_VERSION#zopfli-}"
LICENSE_SPDX="Apache-2.0"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building zopfli
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ git make"
DEB_DEP_PKGS="cmake gcc g++ git make"
SLES_DEP_PKGS="cmake gcc gcc-c++ git make"

# =============================================================================
# custom_install: Build and wrap zopfli as a Python wheel
# =============================================================================
custom_install() {
    local prefix staging source_dir="${PWD}"
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    staging="${source_dir}/wheel_staging"

    mkdir -p "${prefix}" || return 1

    cmake -S "${source_dir}" -B "${source_dir}/build" \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="${prefix}" || return 1
    cmake --build "${source_dir}/build" -j"$(nproc)" || return 1
    cmake --install "${source_dir}/build" || return 1

    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    rm -rf "${staging}"
    mkdir -p "${staging}/zopfli" || return 1
    cp -r "${prefix}/." "${staging}/zopfli/" || return 1
    rm -f "${staging}/zopfli/env.sh" "${staging}/zopfli/manifest.json"
    touch "${staging}/zopfli/__init__.py"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in" || return 1
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml" || return 1
    _copy_license "${staging}"
    python -m build --no-isolation --wheel --outdir dist "${staging}" || return 1
}

# =============================================================================
# custom_test_command: Exercise the built binary with a gzip round-trip
# =============================================================================
custom_test_command() {
    local bin tmp
    bin="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")/bin/zopfli"
    tmp="$(mktemp -d)" || return 1
    seq 1 50000 > "${tmp}/in.txt" || return 1
    "${bin}" -c "${tmp}/in.txt" > "${tmp}/out.gz" || return 1
    gzip -dc "${tmp}/out.gz" > "${tmp}/out.txt" || return 1
    cmp "${tmp}/in.txt" "${tmp}/out.txt" || return 1
    rm -rf "${tmp}"
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
