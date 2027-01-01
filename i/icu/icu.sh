#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : icu
# Version       : release-73-1
# Source repo   : https://github.com/unicode-org/icu
# Tested on     : UBI:9.6
# Language      : C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - Builds ICU4C and packages its native files with a version-only Python module
#   - The requested source tag release-73-1 maps to Python wheel version 73.1
#   - Runs ICU4C native tests when the native build directory is present
#   - Runs pytest if upstream Python tests are present, then validates the wheel
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="icu"
ICU_REQUESTED_VERSION="${1:-release-73-1}"
PACKAGE_VERSION="${ICU_REQUESTED_VERSION#v}"
PACKAGE_URL="https://github.com/unicode-org/icu.git"
CLONE_DIR="icu"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="icu"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ make python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ make python3-devel python3-pip"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="Unicode-DFS-2016"
BUILD_WHEEL="false"

# =============================================================================
# Helper: run upstream pytest tests if this source tree has any
# =============================================================================
_run_pytest_if_present() {
    local repo_dir="$1"
    local test_root=""

    for candidate in tests test; do
        if [[ -d "${repo_dir}/${candidate}" ]] && find "${repo_dir}/${candidate}" -maxdepth 5 -type f \( -name 'test_*.py' -o -name '*_test.py' \) | grep -q .; then
            test_root="${repo_dir}/${candidate}"
            break
        fi
    done

    if [[ -n "${test_root}" ]]; then
        log_info "Running upstream pytest suite: ${test_root}"
        python -m pytest "${test_root}" -o "addopts="
    else
        log_info "No upstream pytest tests found for ${PACKAGE_NAME}"
    fi
}

# =============================================================================
# custom_install: Build ICU4C artifact and prepare Python wheel project
# =============================================================================
pre_build() {
    # Use the declared GCC toolchain for the C++ build; retain all native tests.
    export CC=gcc CXX=g++
    command -v "${CC}" >/dev/null && command -v "${CXX}" >/dev/null || return 1
    local minor
    minor="$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" || return 1
    ARTIFACT_WORKSPACE="${ARTIFACT_WORKSPACE}/${PACKAGE_NAME}-python${minor}"
    export ARTIFACT_WORKSPACE
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    "${CXX}" --version > "${OUTPUT_DIR}/native-tests/compiler.log" || return 1
}

custom_install() {
    local SOURCE_DIR ICU_SRC ICU_ARTIFACT_DIR ICU_LIB_DIR ICU_PY_VERSION MAKE_JOBS
    SOURCE_DIR="$(pwd)"
    ICU_SRC="${SOURCE_DIR}/icu4c/source"
    ICU_ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"
    ICU_LIB_DIR="${ICU_ARTIFACT_DIR}/lib"
    ICU_PY_VERSION="${ICU_REQUESTED_VERSION#release-}"
    ICU_PY_VERSION="${ICU_PY_VERSION//-/.}"
    MAKE_JOBS="${MAKE_JOBS:-1}"
    ICU_NATIVE_BUILD_DIR="${ICU_SRC}/build"
    python "${SCRIPT_DIR}/prepare_tests.py" "${SOURCE_DIR}" "${OUTPUT_DIR}/native-tests" || return 1

    if [[ ! -d "${ICU_SRC}" ]]; then
        log_error "ICU4C source directory not found: ${ICU_SRC}"
        return 1
    fi

    # bundled-license-utils.sh looks under ARTIFACT_DIR/*/manifest.json.
    # For tiered builds ARTIFACT_WORKSPACE=/artifacts and this artifact is
    # /artifacts/icu/<version>, so expose /artifacts/icu as the scan root.
    export ARTIFACT_DIR="$(dirname "${ICU_ARTIFACT_DIR}")"

    if [[ -f "${ICU_ARTIFACT_DIR}/env.sh" ]]; then
        log_info "icu artifact already exists at ${ICU_ARTIFACT_DIR}"
        # shellcheck source=/dev/null
        source "${ICU_ARTIFACT_DIR}/env.sh"
        ICU_LIB_DIR="${ICU_LIBRARY_DIR:-${ICU_LIB_DIR}}"
    else
        rm -rf "${ICU_ARTIFACT_DIR}" "${ICU_NATIVE_BUILD_DIR}"
        mkdir -p "${ICU_ARTIFACT_DIR}"

        log_info "Building ICU4C ${ICU_REQUESTED_VERSION} with make -j${MAKE_JOBS}..."
        pushd "${ICU_SRC}" >/dev/null
        mkdir build
        cd build
        ../configure --prefix="${ICU_ARTIFACT_DIR}" --disable-samples || return 1
        make -j"${MAKE_JOBS}" || return 1
        make install || return 1
        popd >/dev/null

        if [[ -f "${SOURCE_DIR}/LICENSE" ]]; then
            cp "${SOURCE_DIR}/LICENSE" "${ICU_ARTIFACT_DIR}/LICENSE" || { log_error "Failed to copy ICU license"; return 1; }
        else
            log_warn "No upstream ICU license file found"
        fi

        cp "${SCRIPT_DIR}/env.sh" "${ICU_ARTIFACT_DIR}/env.sh" || return 1

        generate_artifact_manifest "${ICU_ARTIFACT_DIR}" \
            "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
            "${PACKAGE_URL}" "${LICENSE_SPDX}"
    fi

    if [[ ! -d "${ICU_ARTIFACT_DIR}/include/unicode" ]]; then
        log_error "ICU headers were not found under ${ICU_ARTIFACT_DIR}/include/unicode"
        return 1
    fi

    if ! ls "${ICU_LIB_DIR}"/libicuuc.so* >/dev/null 2>&1; then
        log_error "ICU shared libraries were not found under ${ICU_LIB_DIR}"
        return 1
    fi

    export ICU_PREFIX="${ICU_ARTIFACT_DIR}"
    export ICU_INCLUDE_DIR="${ICU_ARTIFACT_DIR}/include"
    export ICU_LIBRARY_DIR="${ICU_LIB_DIR}"
    export ICU_NATIVE_BUILD_DIR
    export ICU_PYTHON_PACKAGE_VERSION="${ICU_PY_VERSION}"
    export PATH="${ICU_ARTIFACT_DIR}/bin:${PATH}"
    export LD_LIBRARY_PATH="${ICU_LIB_DIR}:${LD_LIBRARY_PATH:-}"
    export LIBRARY_PATH="${ICU_LIB_DIR}:${LIBRARY_PATH:-}"
    export CPATH="${ICU_ARTIFACT_DIR}/include:${CPATH:-}"
    export PKG_CONFIG_PATH="${ICU_LIB_DIR}/pkgconfig:${PKG_CONFIG_PATH:-}"
    export CMAKE_PREFIX_PATH="${ICU_ARTIFACT_DIR}:${CMAKE_PREFIX_PATH:-}"
    export CFLAGS="-I${ICU_ARTIFACT_DIR}/include ${CFLAGS:-}"
    export CXXFLAGS="-I${ICU_ARTIFACT_DIR}/include ${CXXFLAGS:-}"
    export LDFLAGS="-L${ICU_LIB_DIR} ${LDFLAGS:-}"

    log_info "Preparing native ICU payload with a version-only Python module..."
    # Clear old setuptools output; the native build is under icu4c/source/build.
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/python_wrapper_src" "${SOURCE_DIR}/build" "${SOURCE_DIR}/dist"
    mkdir -p "${SOURCE_DIR}/python_package/icu"
    cp -aL "${ICU_ARTIFACT_DIR}/." "${SOURCE_DIR}/python_package/icu/" || return 1
    # These describe the original artifact prefix, not the installed wheel.
    rm -f "${SOURCE_DIR}/python_package/icu/env.sh" "${SOURCE_DIR}/python_package/icu/manifest.json"
    cp "${SCRIPT_DIR}/__init__.py" "${SOURCE_DIR}/python_package/icu/__init__.py" || return 1

    cp "${SCRIPT_DIR}/setup.py" "${SOURCE_DIR}/setup.py" || return 1

    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml" || return 1

    if [[ ! -f "${SOURCE_DIR}/LICENSE" && -f "${ICU_ARTIFACT_DIR}/LICENSE" ]]; then
        cp "${ICU_ARTIFACT_DIR}/LICENSE" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    fi

    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    git rev-parse HEAD > "${OUTPUT_DIR}/native-tests/source-commit.txt" || return 1
    python -m build --wheel --no-isolation || return 1
}

# =============================================================================
# custom_test_command: Run ICU native tests, pytest if present, and wheel smoke test
# =============================================================================
custom_test_command() {
    local repo_dir make_jobs native_build
    repo_dir="$(pwd)"
    make_jobs="${MAKE_JOBS:-1}"
    native_build="${ICU_NATIVE_BUILD_DIR:-${repo_dir}/icu4c/source/build}"

    if [[ -f "${native_build}/Makefile" ]]; then
        log_info "Running ICU4C native make check suite..."
        local statuses
        make -C "${native_build}" -j"${make_jobs}" check 2>&1 | tee "${OUTPUT_DIR}/native-tests/make-check.log"
        statuses=("${PIPESTATUS[@]}")
        [[ ${statuses[0]} -eq 0 && ${statuses[1]} -eq 0 ]] || return 1
    else
        log_error "Required ICU native test build is missing"
        return 1
    fi

    _run_pytest_if_present "${repo_dir}" || return 1

    log_info "Checking the installed ICU wheel version..."
    local expected
    expected="${ICU_REQUESTED_VERSION#release-}"
    expected="${expected//-/.}"
    (cd /tmp && python -I "${SCRIPT_DIR}/icu_smoke.py" "${expected}" "${OUTPUT_DIR}")
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
