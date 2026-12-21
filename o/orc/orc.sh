#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : orc
# Version       : v2.0.1
# Source repo   : https://github.com/apache/orc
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
#   - C++ library built with cmake (static) and wrapped as a wheel
#   - Java library is not built; protobuf, zlib and the other codecs are fetched by upstream's cmake
#   - C++ library built with cmake
#   - Compiled extension makes the wheel architecture-specific
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="orc"
PACKAGE_VERSION="${1:-v2.0.1}"
PACKAGE_URL="https://github.com/apache/orc"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="orc"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
# protobuf_ep (vendored protobuf 3.5.1) fails to build; use the pipeline's protobuf artifact via PROTOBUF_HOME.
BUILD_DEPS="protobuf:3.20.2"
LICENSE_SPDX="Apache-2.0"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: pre_packages: before the distro packages are installed
pre_packages() {
    # ORC's getLocalTimezone() opens the literal path /etc/localtime (c++/src/Timezone.cc), which this container lacks.
    [ -e /etc/localtime ] || sudo ln -sf /usr/share/zoneinfo/UTC /etc/localtime
}

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix dest staging
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    dest="${PWD}/_install_root"
    staging="${PWD}/_wheel_staging"

    # BUILD_JAVA=OFF: the Java library needs maven and is not part of the C++ artifact.
    # -Wno-error flags are those of the validated devtest build command.
    cmake -S . -B build \
        -DCMAKE_INSTALL_PREFIX="${prefix}" \
        -DCMAKE_BUILD_TYPE=RelWithDebInfo \
        -DBUILD_SHARED_LIBS=OFF \
        -DBUILD_JAVA=OFF \
        -DBUILD_CPP_TESTS=ON \
        -DCMAKE_CXX_FLAGS="-Wno-error=stringop-overflow -Wno-error=maybe-uninitialized -Wno-error=unused-parameter" || return 1
    cmake --build build -j4 || return 1

    rm -rf "${dest}"
    DESTDIR="${dest}" cmake --install build || return 1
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
    ctest -V --test-dir "${PWD}/build"
}

export PROTOBUF_HOME="${ARTIFACT_WORKSPACE}/protobuf/3.20.2"

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
