#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : fontconfig
# Version       : 2.16.2
# Source repo   : https://gitlab.freedesktop.org/fontconfig/fontconfig
# Tested on     : UBI:9.6
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - Builds the fontconfig C library with Meson/Ninja and installs it as an artifact
#   - Packages the native installation with a version-only Python module
#   - Requires the native Meson and upstream pytest suites; preserves test receipts
#   - Validates the installed wheel with a Python smoke test
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="fontconfig"
PACKAGE_VERSION="${1:-2.16.2}"
PACKAGE_URL="https://gitlab.freedesktop.org/fontconfig/fontconfig.git"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="fontconfig"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
# These UBI repositories lack gperf/json-c-devel RPMs. Meson uses the upstream
# gperf wrap fallback; bootstrap json-c below for the native configuration test.
RH_DEP_PKGS="git gcc gcc-c++ cmake make pkgconf-pkg-config freetype-devel expat-devel curl unzip python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ cmake make pkg-config libfreetype-dev libexpat1-dev libjson-c-dev gperf curl unzip python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ cmake make pkg-config freetype2-devel libexpat-devel libjson-c-devel gperf curl unzip python3-devel python3-pip"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="MIT"
# Build before the template's test phase, so it installs the repaired wheel.
# The template then uses its standard install/test success reporting path.
BUILD_WHEEL="false"

# =============================================================================
# pre_test: dependencies used by upstream Python tests
# =============================================================================
pre_test() {
    python -m pip install --upgrade requests meson ninja pytest-tap
}

# json-c is used only by the upstream configuration test, not by libfontconfig.
prepare_native_test_dependencies() {
    if ! pkg-config --exists json-c; then
        local deps="${PWD}/.native-test-deps"
        local commit="41a55cfcedb54d9c1874f2f0eb07b504091d7e37"
        log_info "Building pinned json-c 0.18 for the native configuration test..."
        mkdir -p "${deps}" || return 1
        if [[ ! -d "${deps}/json-c/.git" ]]; then
            git clone --depth 1 --branch json-c-0.18-20240915 \
                https://github.com/json-c/json-c.git "${deps}/json-c" || return 1
        fi
        [[ "$(git -C "${deps}/json-c" rev-parse HEAD)" == "${commit}" ]] || return 1
        cmake -S "${deps}/json-c" -B "${deps}/build" \
            -DCMAKE_INSTALL_PREFIX="${deps}/prefix" -DCMAKE_INSTALL_LIBDIR=lib \
            -DCMAKE_POSITION_INDEPENDENT_CODE=ON -DBUILD_SHARED_LIBS=OFF \
            -DBUILD_STATIC_LIBS=ON -DBUILD_TESTING=OFF -DBUILD_APPS=OFF \
            -DDISABLE_EXTRA_LIBS=ON || return 1
        cmake --build "${deps}/build" --parallel 2 || return 1
        cmake --install "${deps}/build" || return 1
        printf '%s\n' "${commit}" > "${deps}/source-commit.txt"
        export PKG_CONFIG_PATH="${deps}/prefix/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
    fi
    pkg-config --exists json-c || return 1
}

# =============================================================================
# custom_install: Build fontconfig artifact and prepare Python wheel project
# =============================================================================
custom_install() {
    local FONTCONFIG_ARTIFACT_DIR
    FONTCONFIG_ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    local SOURCE_DIR
    SOURCE_DIR="$(pwd)"

    prepare_native_test_dependencies || return 1

    local NATIVE_BUILD_DIR="${SOURCE_DIR}/.native-build"
    local PKG_VERSION_CLEAN="${PACKAGE_VERSION#v}"
    local FONTCONFIG_LIB_DIR="${FONTCONFIG_ARTIFACT_DIR}/lib"
    local FONTCONFIG_LICENSE_FILE=""

    for candidate in COPYING LICENSE LICENSE.md COPYING.txt; do
        if [[ -f "${candidate}" ]]; then
            FONTCONFIG_LICENSE_FILE="${candidate}"
            break
        fi
    done

    # bundled-license-utils.sh looks under ARTIFACT_DIR/*/manifest.json.
    # For tiered builds ARTIFACT_WORKSPACE=/artifacts and this artifact is
    # /artifacts/fontconfig/<version>, so expose /artifacts/fontconfig as the scan root.
    export ARTIFACT_DIR="$(dirname "${FONTCONFIG_ARTIFACT_DIR}")"

    # A cached installation alone cannot provide this checkout's native tests.
    if [[ -f "${FONTCONFIG_ARTIFACT_DIR}/env.sh" && -f "${NATIVE_BUILD_DIR}/build.ninja" ]]; then
        log_info "fontconfig artifact already exists at ${FONTCONFIG_ARTIFACT_DIR}"
        # shellcheck source=/dev/null
        source "${FONTCONFIG_ARTIFACT_DIR}/env.sh"
        FONTCONFIG_LIB_DIR="${FONTCONFIG_LIBRARY_DIR:-${FONTCONFIG_LIB_DIR}}"
        if [[ ! -d "${FONTCONFIG_LIB_DIR}" && -d "${FONTCONFIG_ARTIFACT_DIR}/lib64" ]]; then
            FONTCONFIG_LIB_DIR="${FONTCONFIG_ARTIFACT_DIR}/lib64"
        fi
    else
        log_info "Installing Meson and Ninja build tools..."
        pip install --upgrade meson ninja pytest pytest-tap requests || return 1

        log_info "Building fontconfig C library and native tests..."
        mkdir -p "${FONTCONFIG_ARTIFACT_DIR}"
        rm -rf "${NATIVE_BUILD_DIR}"

        meson setup "${NATIVE_BUILD_DIR}" \
            --prefix="${FONTCONFIG_ARTIFACT_DIR}" \
            --libdir=lib \
            --buildtype=release \
            -Ddoc=disabled \
            -Ddoc-txt=disabled \
            -Ddoc-man=disabled \
            -Ddoc-pdf=disabled \
            -Ddoc-html=disabled \
            -Dnls=disabled \
            -Dtests=enabled \
            -Ddefault_library=shared \
            -Dfontations=disabled \
            -Dtools=enabled \
            -Dcache-build=disabled \
            -Dxml-backend=expat || { log_error "Meson configuration failed"; return 1; }

        meson compile -C "${NATIVE_BUILD_DIR}" || { log_error "fontconfig build failed"; return 1; }
        meson install -C "${NATIVE_BUILD_DIR}" || { log_error "fontconfig install failed"; return 1; }

        if [[ ! -d "${FONTCONFIG_LIB_DIR}" && -d "${FONTCONFIG_ARTIFACT_DIR}/lib64" ]]; then
            FONTCONFIG_LIB_DIR="${FONTCONFIG_ARTIFACT_DIR}/lib64"
        fi

        if [[ -n "${FONTCONFIG_LICENSE_FILE}" ]]; then
            cp "${FONTCONFIG_LICENSE_FILE}" "${FONTCONFIG_ARTIFACT_DIR}/LICENSE" || { log_error "Failed to copy fontconfig license"; return 1; }
        else
            log_warn "No upstream fontconfig license file found"
        fi

        cp "${SCRIPT_DIR}/env.sh" "${FONTCONFIG_ARTIFACT_DIR}/env.sh" || return 1

        generate_artifact_manifest "${FONTCONFIG_ARTIFACT_DIR}" \
            "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
            "${PACKAGE_URL}" "${LICENSE_SPDX}"
    fi

    if [[ -n "${FONTCONFIG_LICENSE_FILE}" && ! -f "${FONTCONFIG_ARTIFACT_DIR}/LICENSE" ]]; then
        cp "${FONTCONFIG_LICENSE_FILE}" "${FONTCONFIG_ARTIFACT_DIR}/LICENSE" || { log_error "Failed to copy fontconfig license"; return 1; }
    fi

    if [[ ! -d "${FONTCONFIG_ARTIFACT_DIR}/include/fontconfig" ]]; then
        log_error "fontconfig headers were not found under ${FONTCONFIG_ARTIFACT_DIR}/include/fontconfig"
        return 1
    fi

    if ! ls "${FONTCONFIG_LIB_DIR}"/libfontconfig.so* >/dev/null 2>&1; then
        log_error "libfontconfig shared library was not found under ${FONTCONFIG_LIB_DIR}"
        return 1
    fi

    export FONTCONFIG_PREFIX="${FONTCONFIG_ARTIFACT_DIR}"
    export FONTCONFIG_INCLUDE_DIR="${FONTCONFIG_ARTIFACT_DIR}/include"
    export FONTCONFIG_LIBRARY_DIR="${FONTCONFIG_LIB_DIR}"
    export FONTCONFIG_PATH="${FONTCONFIG_ARTIFACT_DIR}/etc/fonts"
    export FONTCONFIG_FILE="${FONTCONFIG_ARTIFACT_DIR}/etc/fonts/fonts.conf"
    export PATH="${FONTCONFIG_ARTIFACT_DIR}/bin:${PATH}"
    export LD_LIBRARY_PATH="${FONTCONFIG_LIB_DIR}:${LD_LIBRARY_PATH:-}"
    export LIBRARY_PATH="${FONTCONFIG_LIB_DIR}:${LIBRARY_PATH:-}"
    export CPATH="${FONTCONFIG_ARTIFACT_DIR}/include:${CPATH:-}"
    export PKG_CONFIG_PATH="${FONTCONFIG_LIB_DIR}/pkgconfig:${PKG_CONFIG_PATH:-}"
    export CMAKE_PREFIX_PATH="${FONTCONFIG_ARTIFACT_DIR}:${CMAKE_PREFIX_PATH:-}"
    export FONTCONFIG_PYTHON_VERSION="${PKG_VERSION_CLEAN}"

    log_info "Preparing native fontconfig payload with a version-only Python module..."
    # Clear old setuptools output so retired Python binding modules cannot leak into the wheel.
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/python_wrapper_src" "${SOURCE_DIR}/build" "${SOURCE_DIR}/dist"
    mkdir -p "${SOURCE_DIR}/python_package/fontconfig"
    cp -aL "${FONTCONFIG_ARTIFACT_DIR}/." "${SOURCE_DIR}/python_package/fontconfig/" || return 1
    # These describe the original artifact prefix, not the installed wheel.
    rm -f "${SOURCE_DIR}/python_package/fontconfig/env.sh" "${SOURCE_DIR}/python_package/fontconfig/manifest.json"
    cp "${SCRIPT_DIR}/__init__.py" "${SOURCE_DIR}/python_package/fontconfig/__init__.py" || return 1

    cp "${SCRIPT_DIR}/setup.py" "${SOURCE_DIR}/setup.py" || return 1

    cp "${SCRIPT_DIR}/MANIFEST.in" "${SOURCE_DIR}/MANIFEST.in" || return 1

    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml" || return 1

    if [[ -n "${FONTCONFIG_LICENSE_FILE}" ]]; then
        cp "${FONTCONFIG_LICENSE_FILE}" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    elif [[ -f "${FONTCONFIG_ARTIFACT_DIR}/LICENSE" ]]; then
        cp "${FONTCONFIG_ARTIFACT_DIR}/LICENSE" "${SOURCE_DIR}/LICENSE" || { log_error "Failed to copy wrapper license"; return 1; }
    else
        log_warn "No license file available for wrapper package"
    fi

    log_info "Building the fontconfig wheel before the installed-wheel test phase..."
    python -m build --wheel --no-isolation || return 1
    log_info "Wheel built; template will repair, install, and test it."
}

# =============================================================================
# custom_test_command: Run native tests, upstream pytest, and wheel smoke test
# =============================================================================
custom_test_command() {
    local repo_dir
    repo_dir="$(pwd)"

    if [[ ! -f "${repo_dir}/.native-build/build.ninja" || ! -x "${repo_dir}/.native-build/fc-query/fc-query" || ! -f "${repo_dir}/test/test_issue431.py" ]]; then
        log_error "The native build and upstream tests are required; refusing a smoke-only pass"
        return 1
    fi

    local evidence_dir="${OUTPUT_DIR}/native-tests"
    local native_status=0
    mkdir -p "${evidence_dir}" || return 1
    git rev-parse HEAD > "${evidence_dir}/source-commit.txt" || return 1
    pkg-config --modversion json-c > "${evidence_dir}/json-c-version.txt" || return 1
    if [[ -f "${repo_dir}/.native-test-deps/source-commit.txt" ]]; then
        cp "${repo_dir}/.native-test-deps/source-commit.txt" "${evidence_dir}/json-c-source-commit.txt" || return 1
    fi
    meson introspect --tests "${repo_dir}/.native-build" > "${evidence_dir}/introspection.json" || return 1
    log_info "Running fontconfig native Meson test suite..."
    meson test -C "${repo_dir}/.native-build" --print-errorlogs || native_status=$?
    cp "${repo_dir}/.native-build/meson-logs/"testlog.* "${evidence_dir}/" || return 1
    [[ "${native_status}" -eq 0 ]] || return "${native_status}"

    log_info "Running fontconfig upstream pytest suite..."
    builddir="${repo_dir}/.native-build/test" python -m pytest "${repo_dir}/test" -o "addopts=" \
        --junitxml="${evidence_dir}/upstream-pytest.xml" || return 1

    log_info "Checking the installed fontconfig wheel version..."
    (cd /tmp && python -I "${SCRIPT_DIR}/fontconfig_smoke.py" "${PACKAGE_VERSION#v}")
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
