#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : freetds
# Version       : v1.3.18
# Source repo   : https://github.com/FreeTDS/freetds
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
PACKAGE_NAME="freetds"
PACKAGE_VERSION="${1:-v1.3.18}"
PACKAGE_URL="https://github.com/FreeTDS/freetds"

# =========================================================================
# OPTIONAL: Build configuration
# =========================================================================
PROVIDES_ARTIFACT="freetds"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
# _copy_license searches ${PWD} for this name; upstream ships COPYING.txt
LICENSE_FILE="COPYING.txt"
LICENSE_SPDX="GPL-2.0-only"

# =========================================================================
# REQUIRED: Dependencies
# autoconf automake libtool: needed by autogen.sh / autoreconf
# =========================================================================
RH_DEP_PKGS="make autoconf automake libtool perl"
DEB_DEP_PKGS="make autoconf automake libtool perl"
SLES_DEP_PKGS="make autoconf automake libtool perl"

# ============================================================================
# CALLBACK: post_clone: pre-seed autoconf cache for s390x big-endian detection
# ============================================================================
post_clone() {
    # =========================================================================
    # Pre-seed autoconf cache to fix big-endian detection on s390x
    # =========================================================================
    # Runtime endian probe fails in s390x containers; pre-seed config.cache to define WORDS_BIGENDIAN.
    echo 'ac_cv_c_bigendian=yes' > config.cache
}

# =======================================================
# CALLBACK: pre_build: in the build env, before the build
# =======================================================
pre_build() {
    # =========================================================================
    # Build gperf from source (required by autogen.sh, not in UBI 9 repos)
    # =========================================================================
    build_gperf_from_source || return 1
}

# ===========================================================
# CALLBACK: custom_install: replaces the default install step
# ===========================================================
custom_install() {
    local prefix staging source_dir="${PWD}"
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    staging="${source_dir}/wheel_staging"
    mkdir -p "${prefix}" || return 1

    # =========================================================================
    # Fetch missing m4 macros and build the C library via autoconf/automake
    # =========================================================================
    # AM_ICONV m4 macros missing from the release tag; fetched from the upstream master commit.
    local m4_file
    for m4_file in iconv lib-link lib-prefix lib-ld host-cpu-c-abi; do
        curl --http1.1 -fSL --retry 2 --retry-all-errors -o "m4/${m4_file}.m4" \
            "https://raw.githubusercontent.com/FreeTDS/freetds/2fb90e2d002ad9059fbd7a46feca3fff7d422876/m4/${m4_file}.m4" || return 1
    done

    sh ./autogen.sh --prefix="${prefix}" --cache-file=config.cache || return 1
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
    mkdir -p "${staging}/freetds" || return 1
    cp -r "${prefix}/." "${staging}/freetds/" || return 1
    rm -f "${staging}/freetds/env.sh" "${staging}/freetds/manifest.json"
    touch "${staging}/freetds/__init__.py"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.cfg" > "${staging}/setup.cfg"
    cp "${SCRIPT_DIR}/setup.py"      "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in"   "${staging}/MANIFEST.in"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    _copy_license "${staging}"
    python -m build --no-isolation --wheel --outdir dist "${staging}" || return 1
}

# ==============================================================================================
# CALLBACK: custom_test_command: replaces the default test command
# Full test suite requires a live SQL Server; only src/utils and src/replacements run standalone.
# ==============================================================================================
custom_test_command() {
    # =========================================================================
    # Run self-contained unit tests that do not require a live SQL Server
    # =========================================================================
    make -C src/utils check
    make -C src/replacements check
}

# ==========================================================================
# CALLBACK: build_gperf_from_source: build gperf from source
# gperf is not available in UBI 9 package repositories; install to
# ${HOME}/.local so it persists across build attempts without needing root.
# ==========================================================================
build_gperf_from_source() {
    local version="3.1"
    local prefix="${HOME}/.local"
    # Skip if gperf was already installed by a previous attempt
    if [ -x "${prefix}/bin/gperf" ]; then
        return 0
    fi

    # =========================================================================
    # Download and extract gperf source tarball
    # =========================================================================
    local build_dir="${HOME}/gperf-build"
    rm -rf "${build_dir}"
    mkdir -p "${build_dir}"
    curl --http1.1 -fSL --retry 2 --retry-all-errors \
        "https://ftp.gnu.org/pub/gnu/gperf/gperf-${version}.tar.gz" -o "${build_dir}/gperf.tar.gz" || return 1
    tar -xf "${build_dir}/gperf.tar.gz" -C "${build_dir}" --strip-components=1 || return 1

    # =========================================================================
    # Configure, build, and install gperf
    # =========================================================================
    (
        cd "${build_dir}"
        ./configure --prefix="${prefix}" || return 1
        make -j"$(nproc)" || return 1
        make install || return 1
    ) || return 1
    rm -rf "${build_dir}"
}

export PATH="${HOME}/.local/bin:${PATH}"

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
