#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : re2
# Version       : 2024-07-02
# Source repo   : https://github.com/google/re2/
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
#   - C++ library built with cmake as shared libre2, wrapped whole into a wheel
#   - Compiled libraries make the wheel architecture-specific
#   - abseil-cpp comes from the artifact of the same name (BUILD_DEPS)
#   - googletest and benchmark (needed only by the test suite) are built from source
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="re2"
PACKAGE_VERSION="${1:-2024-07-02}"
PACKAGE_URL="https://github.com/google/re2/"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="re2"
# The date tag's hyphens separate digits, so they become dots.
ARTIFACT_VERSION="${PACKAGE_VERSION//-/.}"
BUILD_DEPS="abseil-cpp"
LICENSE_SPDX="BSD-3-Clause"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# OPTIONAL: Build configuration
# Prefix of the test-only dependencies, kept in ${HOME} so a retry reuses it.
TEST_DEPS_PREFIX="${HOME}/re2-test-deps"

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    build_googletest_from_source || return 1
    build_benchmark_from_source || return 1
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix dest staging
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    dest="${PWD}/_install_root"
    staging="${PWD}/_wheel_staging"

    # abslConfig.cmake references GTest::gtest/gmock, which must exist before find_package(absl) at CMakeLists.txt:84.
    cmake -S . -B build -DCMAKE_BUILD_TYPE=Release \
        -DBUILD_SHARED_LIBS=ON -DRE2_BUILD_TESTING=ON \
        -DCMAKE_PREFIX_PATH="${TEST_DEPS_PREFIX}" \
        -DCMAKE_PROJECT_INCLUDE="${TEST_DEPS_PREFIX}/lib/cmake/GTest/GTestConfig.cmake" \
        -DCMAKE_INSTALL_PREFIX="${prefix}" || return 1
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
    python -c "import re2" || return 1
    ctest --test-dir "${PWD}/build" --output-on-failure
}

# CALLBACK: build_benchmark_from_source
build_benchmark_from_source() {
    [ -f "${TEST_DEPS_PREFIX}/lib/cmake/benchmark/benchmarkConfig.cmake" ] && return 0
    local src="${PWD}/_benchmark_src"
    rm -rf "${src}"
    git clone --depth 1 --branch v1.9.1 https://github.com/google/benchmark.git "${src}" || return 1
    cmake -S "${src}" -B "${src}/build" -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_INSTALL_LIBDIR=lib \
        -DBENCHMARK_ENABLE_TESTING=OFF -DBENCHMARK_ENABLE_GTEST_TESTS=OFF \
        -DCMAKE_INSTALL_PREFIX="${TEST_DEPS_PREFIX}" || return 1
    cmake --build "${src}/build" -j4 || return 1
    cmake --install "${src}/build" || return 1
    [ -f "${TEST_DEPS_PREFIX}/lib/cmake/benchmark/benchmarkConfig.cmake" ] || return 1
}

# CALLBACK: build_googletest_from_source
build_googletest_from_source() {
    [ -f "${TEST_DEPS_PREFIX}/lib/cmake/GTest/GTestConfig.cmake" ] && return 0
    local src="${PWD}/_googletest_src"
    rm -rf "${src}"
    git clone --depth 1 --branch v1.16.0 https://github.com/google/googletest.git "${src}" || return 1
    cmake -S "${src}" -B "${src}/build" -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_INSTALL_PREFIX="${TEST_DEPS_PREFIX}" || return 1
    cmake --build "${src}/build" -j4 || return 1
    cmake --install "${src}/build" || return 1
    [ -f "${TEST_DEPS_PREFIX}/lib/cmake/GTest/GTestConfig.cmake" ] || return 1
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
