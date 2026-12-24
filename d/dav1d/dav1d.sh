#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : dav1d
# Version       : 1.2.1
# Source repo   : https://code.videolan.org/videolan/dav1d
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
#   - C library built with meson
#   - Compiled extension makes the wheel architecture-specific
#   - System packages needed: meson
#   - Custom callbacks: custom_install, custom_test_command
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="dav1d"
PACKAGE_VERSION="${1:-1.2.1}"
PACKAGE_URL="https://code.videolan.org/videolan/dav1d"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="dav1d"
ARTIFACT_VERSION="${PACKAGE_VERSION}"
LICENSE_SPDX="BSD-2-Clause"

# REQUIRED: Dependencies
RH_DEP_PKGS="meson"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix dest staging
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    dest="${PWD}/_install_root"
    staging="${PWD}/_wheel_staging"

    meson setup build . --prefix="${prefix}" --buildtype=release \
        -Dlibdir=lib -Denable_tests=true || return 1
    meson compile -C build -j4 || return 1

    rm -rf "${dest}"
    DESTDIR="${dest}" meson install -C build --no-rebuild || return 1
    [ -d "${dest}${prefix}" ] || return 1
    mkdir -p "${prefix}"
    cp -a "${dest}${prefix}/." "${prefix}/" || return 1

    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    rm -rf "${staging}"
    mkdir -p "${staging}/${PACKAGE_NAME}" || return 1
    cp -r "${dest}${prefix}/." "${staging}/${PACKAGE_NAME}/" || return 1
    touch "${staging}/${PACKAGE_NAME}/__init__.py"
    _copy_license "${staging}"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"

    python -m build --wheel --no-isolation --outdir "${PWD}/dist" "${staging}" || return 1
    ls "${PWD}"/dist/*.whl > /dev/null || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    meson test -C build
}

# auditwheel resolves bin/dav1d's libdav1d.so.6 through LD_LIBRARY_PATH (ValueError: ... "libdav1d.so.6" could not be located)
export LD_LIBRARY_PATH="${ARTIFACT_WORKSPACE}/${PROVIDES_ARTIFACT}/${ARTIFACT_VERSION}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
