#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libidn2
# Version       : v2.3.2
# Source repo   : https://gitlab.com/libidn/libidn2.git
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
PACKAGE_NAME="libidn2"
PACKAGE_VERSION="${1:-v2.3.2}"
PACKAGE_URL="https://gitlab.com/libidn/libidn2.git"

# =========================================================================
# OPTIONAL: Build configuration
# =========================================================================
PROVIDES_ARTIFACT="libidn2"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
LICENSE_SPDX="LGPL-3.0-or-later"

# =========================================================================
# REQUIRED: Dependencies
# autoconf/automake/libtool needed by ./bootstrap; patch needed by gnulib .diff files.
# gettext, gengetopt, gperf are absent from UBI 9 repos and built from source.
# =========================================================================
RH_DEP_PKGS="autoconf automake libtool patch"
DEB_DEP_PKGS="autoconf automake libtool patch"
SLES_DEP_PKGS="autoconf automake libtool patch"

# =========================================================================
# OPTIONAL: Versions and prefixes for tools built from source
# =========================================================================
GETTEXT_VERSION="0.22.5"
GETTEXT_PREFIX="${HOME}/gettext-${GETTEXT_VERSION}"
# gengetopt is not in any enabled RHEL9 repo; needed by make to generate idn2_cmd.c/idn2_cmd.h
GENGETOPT_VERSION="2.23.1"
GENGETOPT_PREFIX="${HOME}/gengetopt-${GENGETOPT_VERSION}"
# gperf is not in any enabled RHEL9 repo; ./bootstrap requires it (bootstrap.conf buildreq)
GPERF_VERSION="3.1"
GPERF_PREFIX="${HOME}/gperf-${GPERF_VERSION}"

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    # =========================================================================
    # Build missing build tools from source (not in UBI 9 repos)
    # =========================================================================
    build_gettext_from_source || return 1
    build_gengetopt_from_source || return 1
    build_gperf_from_source || return 1
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix staging source_dir="${PWD}"
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    staging="${source_dir}/wheel_staging"

    mkdir -p "${prefix}" || return 1

    # =========================================================================
    # Bootstrap and build the C library via autoconf/automake
    # =========================================================================
    ./bootstrap || return 1
    ./configure --prefix="${prefix}" --disable-doc || return 1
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
    mkdir -p "${staging}/libidn2" || return 1
    cp -r "${prefix}/." "${staging}/libidn2/" || return 1
    rm -f "${staging}/libidn2/env.sh" "${staging}/libidn2/manifest.json"
    touch "${staging}/libidn2/__init__.py"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml" || return 1
    _copy_license "${staging}"
    python -m build --no-isolation --wheel --outdir dist "${staging}" || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
# Verifies the shared library loads via ctypes before running the upstream test suite.
custom_test_command() {
    # =========================================================================
    # Smoke-test shared library load, then run upstream tests
    # =========================================================================
    python3 -c 'import ctypes; print(ctypes.cdll.LoadLibrary("libidn2.so.0").idn2_lookup_u8)' && make check
}

# CALLBACK: build_gengetopt_from_source: build gengetopt from source
# Not in UBI 9 repos; needed by make to generate idn2_cmd.c/idn2_cmd.h.
build_gengetopt_from_source() {
    local src="${HOME}/gengetopt-src"
    [ -x "${GENGETOPT_PREFIX}/bin/gengetopt" ] && return 0

    # =========================================================================
    # Download and extract gengetopt source tarball
    # =========================================================================
    mkdir -p "${src}" || return 1
    curl --http1.1 -fSL --retry 2 --retry-all-errors \
        -o "${src}/gengetopt.tar.gz" \
        "https://ftp.gnu.org/gnu/gengetopt/gengetopt-${GENGETOPT_VERSION}.tar.gz" || return 1
    tar -xzf "${src}/gengetopt.tar.gz" -C "${src}" || return 1

    # =========================================================================
    # Configure and install gengetopt (binary only; skip doc/)
    # =========================================================================
    (
        cd "${src}/gengetopt-${GENGETOPT_VERSION}" || exit 1
        ./configure --prefix="${GENGETOPT_PREFIX}" || exit 1
        # only the binary is needed; doc/ requires makeinfo, which the image lacks
        make -C gl -j"$(nproc)" || exit 1
        make -C src -j"$(nproc)" || exit 1
        make -C src install || exit 1
    ) || return 1
    [ -x "${GENGETOPT_PREFIX}/bin/gengetopt" ] || return 1
}

# CALLBACK: build_gettext_from_source: build gettext from source
# autopoint (from gettext) is not in UBI 9 repos; required by ./bootstrap.
build_gettext_from_source() {
    local src="${HOME}/gettext-src"
    [ -x "${GETTEXT_PREFIX}/bin/autopoint" ] && return 0

    # =========================================================================
    # Download and extract gettext source tarball
    # =========================================================================
    mkdir -p "${src}" || return 1
    curl --http1.1 -fSL --retry 2 --retry-all-errors \
        -o "${src}/gettext.tar.gz" \
        "https://ftp.gnu.org/gnu/gettext/gettext-${GETTEXT_VERSION}.tar.gz" || return 1
    tar -xzf "${src}/gettext.tar.gz" -C "${src}" || return 1

    # =========================================================================
    # Configure, build, and install gettext
    # =========================================================================
    (
        cd "${src}/gettext-${GETTEXT_VERSION}" || exit 1
        ./configure --prefix="${GETTEXT_PREFIX}" --disable-static --disable-java \
            --disable-csharp --disable-openmp --without-emacs || exit 1
        make -j"$(nproc)" || exit 1
        make install || exit 1
    ) || return 1
    [ -x "${GETTEXT_PREFIX}/bin/autopoint" ] || return 1
}

# CALLBACK: build_gperf_from_source: build gperf from source
# Not in UBI 9 repos; required by ./bootstrap (bootstrap.conf buildreq).
build_gperf_from_source() {
    local src="${HOME}/gperf-src"
    [ -x "${GPERF_PREFIX}/bin/gperf" ] && return 0

    # =========================================================================
    # Download and extract gperf source tarball
    # =========================================================================
    mkdir -p "${src}" || return 1
    curl --http1.1 -fSL --retry 2 --retry-all-errors \
        -o "${src}/gperf.tar.gz" \
        "https://ftp.gnu.org/gnu/gperf/gperf-${GPERF_VERSION}.tar.gz" || return 1
    tar -xzf "${src}/gperf.tar.gz" -C "${src}" || return 1

    # =========================================================================
    # Configure and install gperf (binary only; skip doc/)
    # =========================================================================
    (
        cd "${src}/gperf-${GPERF_VERSION}" || exit 1
        ./configure --prefix="${GPERF_PREFIX}" || exit 1
        # only the binary is needed; doc/ may require makeinfo, which the image lacks
        make -C lib -j"$(nproc)" || exit 1
        make -C src -j"$(nproc)" || exit 1
        make -C src install || exit 1
    ) || return 1
    [ -x "${GPERF_PREFIX}/bin/gperf" ] || return 1
}

# Ensure all tools built from source are on PATH before bootstrap/configure run
export PATH="${GPERF_PREFIX}/bin:${PATH}"
export PATH="${GENGETOPT_PREFIX}/bin:${PATH}"
export PATH="${GETTEXT_PREFIX}/bin:${PATH}"

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
