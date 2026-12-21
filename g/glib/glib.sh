#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : glib
# Version       : 2.84.2
# Source repo   : https://gitlab.gnome.org/GNOME/glib/
# Tested on     : UBI:9.8
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Keerthana G R <Keerthana.G.R@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - C library built with meson + ninja
#   - custom_install() publishes the artifact and wraps it in a shim wheel
#   - glib has no pyproject.toml or setup.py, so the default build fails
#   - License is COPYING (LGPL-2.1-or-later)
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="glib"
PACKAGE_VERSION="${1:-2.84.2}"
PACKAGE_URL="https://gitlab.gnome.org/GNOME/glib/"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="glib"
ARTIFACT_VERSION="${PACKAGE_VERSION}"
LICENSE_SPDX="LGPL-2.1-or-later"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # meson and ninja are the build system; install them into the build venv
    pip install --upgrade meson ninja

    # Configure, build and install into the artifact prefix
    meson setup _build --prefix="${prefix}" --libdir=lib
    ninja -C _build
    ninja -C _build install

    # Publish the artifact for consumers
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim so the wheel ships the
    # shared objects and headers alongside the Python package marker
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/glib"

    # Copy the entire installed tree into the package subdirectory
    cp -r "${prefix}/." "${staging}/glib/"
    rm -f "${staging}/glib/env.sh" "${staging}/glib/manifest.json"
    touch "${staging}/glib/__init__.py"

    # Place the licence inside the package so it ships in the wheel
    _copy_license "${staging}/glib"

    # Install static packaging files from SCRIPT_DIR (read-only bind-mount)
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${staging}/MANIFEST.in"

    # Build the wheel into dist/ where the template will find it
    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}"
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    # The test venv does not have the build venv's tools
    pip install meson ninja
    # gtester-xmllint-check reads this generated file; it is not a default
    # build target, so --no-rebuild below would leave it missing
    ninja -C _build glib/tests/tmpsample.xml
    # gwakeup/gwakeup-fallback spin 50 threads over 500k wakeups and exceed the
    # default 60s timeout on s390x, so scale every test timeout
    meson test -C _build --no-rebuild --print-errorlogs --timeout-multiplier 10
}

# pip's progress bar prints UTF-8 box-drawing characters (bytes e2 94 81) right
# after "Downloading pip-26.3-py3-none-any.whl (2.0 MB)"; the harness then fails
# with "'charmap' codec can't decode byte 0x81". Top level so the template's own
# pip calls inherit it.
export PIP_PROGRESS_BAR=off
# auditwheel resolves the installed libraries (libglib, libgobject, ...) through
# LD_LIBRARY_PATH; meson strips their RPATH on install. Exported here, not in
# custom_install, because that hook runs in a subshell.
export LD_LIBRARY_PATH="${ARTIFACT_WORKSPACE:-/workspace/artifacts}/${PROVIDES_ARTIFACT}/${ARTIFACT_VERSION}/lib:${LD_LIBRARY_PATH:-}"

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
