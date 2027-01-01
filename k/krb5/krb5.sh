#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : krb5
# Version       : krb5-1.21.3-final
# Source repo   : https://github.com/krb5/krb5
# Tested on     : UBI:9.8
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Sai-Sindhuri-Avulamanda <Sai.Sindhuri.Avulamanda@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - custom_install() installs the prefix, publishes the artifact and wraps the whole prefix in a setuptools shim wheel
#   - License is NOTICE; LICENSE_FILE tells _copy_license where to find it
#   - C++ library built with autoconf
#   - Compiled extension makes the wheel architecture-specific
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="krb5"
PACKAGE_VERSION="${1:-krb5-1.21.3-final}"
if [[ "${PACKAGE_VERSION}" != krb5-* ]]; then
    PACKAGE_VERSION="krb5-${PACKAGE_VERSION}-final"
fi
PACKAGE_URL="https://github.com/krb5/krb5"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="krb5"
ARTIFACT_VERSION="${PACKAGE_VERSION#krb5-}"
ARTIFACT_VERSION="${ARTIFACT_VERSION%-final}"
ARTIFACT_VERSION="${ARTIFACT_VERSION//_/.}"
# upstream's licence text lives in NOTICE
LICENSE_FILE="NOTICE"
LICENSE_SPDX="NOASSERTION"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix dest
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    # install-mkdirs creates every target directory in one pass and the install
    # then runs for minutes; a sibling container's _cleanup_artifact removes
    # ${prefix}/share in that window, so stage the install where only this
    # container can reach it and publish it with one copy
    dest="${PWD}/_dest"
    rm -rf "${dest}"

    (
        cd src || exit 1
        autoreconf --verbose || exit 1
        ./configure --prefix="${prefix}" || exit 1
        make -j"$(nproc)" || exit 1
        make install DESTDIR="${dest}" || exit 1
    ) || return 1

    mkdir -p "${prefix}" || return 1
    cp -a "${dest}${prefix}/." "${prefix}/" || return 1
    rm -rf "${dest}"

    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/krb5"
    cp -r "${prefix}/." "${staging}/krb5/" || return 1
    rm -f "${staging}/krb5/env.sh" "${staging}/krb5/manifest.json"
    touch "${staging}/krb5/__init__.py"
    _copy_license "${staging}"

    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"

    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}" || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    make -C src check
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
