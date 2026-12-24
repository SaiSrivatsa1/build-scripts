#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libllvm
# Version       : llvmorg-14.0.6
# Source repo   : https://github.com/llvm/llvm-project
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
#     a setuptools shim (libllvm), and publishes the artifact for consumers
#
# Notes:
#   - LLVM monorepo built with cmake; source entry point is the llvm/ subdir
#   - custom_install() builds the shared library, wraps the installed prefix in
#   - perl-core and perl are required by LLVM's build system (TableGen scripts)
#   - License is llvm/LICENSE.TXT; LICENSE_FILE tells _copy_license where to find it
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="libllvm"
PACKAGE_VERSION="${1:-llvmorg-14.0.6}"
PACKAGE_URL="https://github.com/llvm/llvm-project"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="libllvm"
ARTIFACT_VERSION="${PACKAGE_VERSION#llvmorg-}"
# upstream licence lives at llvm/LICENSE.TXT in the monorepo checkout
LICENSE_FILE="llvm/LICENSE.TXT"
LICENSE_SPDX="Apache-2.0"

# REQUIRED: Dependencies
# perl-core and perl are required by LLVM's TableGen-based build scripts
RH_DEP_PKGS="cmake perl perl-core"

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # Build LLVM from the llvm/ subdirectory of the monorepo
    mkdir -p build
    cmake -S llvm -B build \
        -DPython3_EXECUTABLE="$(command -v python3)" \
        -DCMAKE_INSTALL_PREFIX="${prefix}" \
        -DLLVM_TARGETS_TO_BUILD=Native \
        -DLLVM_ENABLE_PROJECTS=clang \
        -DLLVM_BUILD_LLVM_DYLIB=ON \
        -DBUILD_SHARED_LIBS=ON \
        -DCMAKE_BUILD_TYPE=Release \
        -DLLVM_BUILD_TESTS=ON \
        -DLLVM_ENABLE_BINDINGS=OFF \
        -G "Unix Makefiles"
    make -C build -j"$(nproc)"
    make -C build install

    # Publish the artifact for consumers
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim so the wheel ships
    # the shared objects and headers alongside the Python package marker
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/libllvm"

    # Copy the entire installed tree into the package subdirectory
    cp -r "${prefix}/." "${staging}/libllvm/"
    rm -f "${staging}/libllvm/env.sh" "${staging}/libllvm/manifest.json"
    touch "${staging}/libllvm/__init__.py"

    # Place the licence inside the package so it ships in the wheel
    _copy_license "${staging}/libllvm"

    # Install static packaging files from SCRIPT_DIR (read-only bind-mount)
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${staging}/MANIFEST.in"

    # Build the wheel; --no-isolation makes pre_build() installs visible
    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}"
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    # lit parses test/Bindings/Go/lit.local.cfg even with LLVM_ENABLE_BINDINGS=OFF;
    # it does 'import pipes' (removed in Python 3.13), so provide pipes.quote via shlex
    mkdir -p "${PWD}/pipes_shim"
    echo "from shlex import quote" > "${PWD}/pipes_shim/pipes.py"
    PYTHONPATH="${PWD}/pipes_shim${PYTHONPATH:+:${PYTHONPATH}}" make -C build check-llvm
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
