#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pdfium
# Version       : chromium/6462
# Source repo   : https://github.com/chromium/pdfium
# Tested on     : UBI:9.3
# Language      : C++
# Script License: BSD 3-Clause License
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - PDFium is a pure C++ library; no PyPI package exists upstream.
#   - pdfium uses GN + ninja exclusively (no CMake).
#   - depot_tools' gn/ninja wrapper scripts require CIPD which fails inside
#     this container. Workarounds:
#       ninja  → installed via PyPI 'ninja' package (real binary, no CIPD).
#       gn     → prebuilt binary at buildtools/linux64/gn (inside the repo,
#                already cloned by the pipeline before custom_install runs).
#       gclient → invoked as plain Python script (gclient.py) to fetch
#                 third_party DEPS; DEPOT_TOOLS_UPDATE=0 suppresses CIPD.
#   - custom_install() builds libpdfium.so then stages it into a
#     py3-none-<platform> carrier wheel using sidecar setup.py / pyproject.toml.
#   - custom_test_command() runs pdfium_smoke.py only (no upstream unit tests).
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="pdfium"
PACKAGE_VERSION="${1:-chromium/6462}"
PACKAGE_URL="https://github.com/chromium/pdfium"

NOARCH="false"

# curl conflicts with curl-minimal already on UBI9 — omitted from deps.
# gcc-toolset-13-libatomic-devel: shared (component) libs link with -latomic.
RH_DEP_PKGS="git make gcc gcc-c++ python3 python3-pip tar \
              glib2-devel libffi-devel fontconfig-devel freetype-devel \
              libjpeg-turbo-devel libpng-devel zlib-devel \
              gcc-toolset-13-libatomic-devel"
DEB_DEP_PKGS="git make gcc g++ python3 python3-pip tar \
              libglib2.0-dev libffi-dev libfontconfig1-dev libfreetype6-dev \
              libjpeg-dev libpng-dev zlib1g-dev"
SLES_DEP_PKGS="git make gcc gcc-c++ python3 python3-pip tar \
               glib2-devel libffi-devel fontconfig-devel freetype2-devel \
               libjpeg62-devel libpng16-devel zlib-devel"

PKG_VER="${PACKAGE_VERSION#chromium/}"
DEPOT_TOOLS_DIR="/workspace/depot_tools"

custom_install() {
    local SOURCE_DIR="/workspace/${PACKAGE_NAME}"
    local BUILD_DIR="${SOURCE_DIR}/out/s390x-release"

    # -------------------------------------------------------------------------
    # 1. Install ninja via PyPI (real binary — no CIPD required)
    # -------------------------------------------------------------------------
    log_info "Installing ninja via pip..."
    pip install ninja
    log_info "ninja: $(ninja --version)"

    # -------------------------------------------------------------------------
    # 2. Build gn from source (prebuilt binaries are CIPD-only, not in repo)
    #    gn source builds with its own bootstrap — only needs python3 + ninja.
    # -------------------------------------------------------------------------
    log_info "Building gn from source..."
    local GN_SRC="/workspace/gn-src"
    local GN_BIN="/workspace/gn-bin"
    # Pinned: gn HEAD (build/target.py) added a strict Arch enum with no s390x,
    # so gen.py fails with "'s390x' is not a valid Arch". This is the last
    # commit before that change; gn C++ source already supports s390x.
    local GN_COMMIT="dec316b912d4b0fdfee84d353342fc28e1d3f210"
    if [[ ! -x "${GN_BIN}/gn" ]]; then
        # Full clone (no --depth): build/gen.py runs
        # 'git describe HEAD --match initial-commit', which needs history + tags.
        rm -rf "${GN_SRC}"
        git clone https://gn.googlesource.com/gn "${GN_SRC}"
        (
            cd "${GN_SRC}"
            git checkout "${GN_COMMIT}"
            python3 build/gen.py --out-path "${GN_SRC}/out"
            # Build only the 'gn' target: the default target also runs
            # check_formatter (needs cipd) and gn's unit tests.
            ninja -C "${GN_SRC}/out" gn
        ) || return 1
        mkdir -p "${GN_BIN}"
        cp "${GN_SRC}/out/gn" "${GN_BIN}/gn"
    fi
    export PATH="${GN_BIN}:${PATH}"
    log_info "gn: $(gn --version)"

    # -------------------------------------------------------------------------
    # 3. Clone depot_tools (for gclient.py only — wrappers NOT added to PATH)
    # -------------------------------------------------------------------------
    log_info "Cloning depot_tools (gclient.py script only)..."
    if [[ ! -d "${DEPOT_TOOLS_DIR}" ]]; then
        git clone --depth 1 \
            https://chromium.googlesource.com/chromium/tools/depot_tools.git \
            "${DEPOT_TOOLS_DIR}"
    fi
    # Current depot_tools needs Python >= 3.11 (enum.StrEnum); the build venv
    # uses 3.10, so run gclient.py with a system Python 3.12 instead.
    if ! command -v python3.12 >/dev/null 2>&1; then
        dnf install -y python3.12
    fi
    export DEPOT_TOOLS_UPDATE=0
    export DEPOT_TOOLS_SKIP_UPDATE=1
    export GCLIENT_PY3=1
    export CHROMIUM_BUILDTOOLS_PATH="${SOURCE_DIR}/buildtools"

    # -------------------------------------------------------------------------
    # 4. Fetch third_party DEPS via gclient.py (bypasses CIPD shell wrapper)
    # -------------------------------------------------------------------------
    log_info "Running gclient.py sync (third_party DEPS, no hooks)..."
    cat > /workspace/.gclient <<'GCLIENT_EOF'
solutions = [
  {
    "name": "pdfium",
    "url": "https://github.com/chromium/pdfium",
    "deps_file": "DEPS",
    "managed": False,
    "custom_deps": {},
    # Skia has no s390x support: with checkout_skia=true, //BUILD.gn adds
    # //skia to gn_check and 'gn gen' asserts "Unsupported target CPU s390x".
    # pdf_use_skia defaults to false, so Skia is not needed for this build.
    "custom_vars": {"checkout_skia": False},
  },
]
GCLIENT_EOF

    (
        cd /workspace
        python3.12 "${DEPOT_TOOLS_DIR}/gclient.py" sync \
            --no-history --shallow --noprehooks --nohooks \
            --revision "pdfium@${PACKAGE_VERSION}" 2>&1 | tail -40
    ) || log_info "gclient sync warnings above non-fatal (CIPD tool steps skipped)"

    # -------------------------------------------------------------------------
    # 5. Configure with GN (standalone shared lib, no V8, no XFA)
    # -------------------------------------------------------------------------
    log_info "Configuring pdfium with GN..."
    mkdir -p "${BUILD_DIR}"
    # is_component_build=true is required to get libpdfium.so: //:pdfium is a
    # component("pdfium"), which is only a source_set (no .so) when it is false.
    cat > "${BUILD_DIR}/args.gn" <<'GN_EOF'
is_debug = false
is_component_build = true
pdf_is_standalone = true
pdf_enable_v8 = false
pdf_enable_xfa = false
use_system_libjpeg = false
use_system_zlib = false
use_custom_libcxx = false
clang_use_chrome_plugins = false
treat_warnings_as_errors = false
GN_EOF

    (
        cd "${SOURCE_DIR}"
        gn gen "out/s390x-release"
    ) || return 1

    # -------------------------------------------------------------------------
    # 6. Build with ninja
    # -------------------------------------------------------------------------
    log_info "Building pdfium with ninja (this may take 10-30 min)..."
    (
        cd "${SOURCE_DIR}"
        ninja -C "out/s390x-release" pdfium -j "$(nproc)"
    ) || return 1

    # -------------------------------------------------------------------------
    # 7. Locate libpdfium.so
    # -------------------------------------------------------------------------
    log_info "Locating libpdfium.so..."
    local SO_FILE
    SO_FILE=$(find "${BUILD_DIR}" -maxdepth 2 -name "libpdfium.so" | head -1)
    if [[ -z "${SO_FILE}" ]]; then
        log_error "libpdfium.so not found. Listing *.so* in build dir:"
        find "${BUILD_DIR}" -maxdepth 3 -name "*.so*" || true
        return 1
    fi
    log_info "Found: ${SO_FILE}"

    # -------------------------------------------------------------------------
    # 8. Stage libpdfium.so and build the carrier wheel
    # -------------------------------------------------------------------------
    log_info "Staging libpdfium.so for wheel packaging..."
    pip install "setuptools<70" wheel build

    local PAYLOAD_DIR="${SOURCE_DIR}/python_package/pdfium"
    rm -rf "${SOURCE_DIR}/python_package" "${SOURCE_DIR}/dist"
    mkdir -p "${PAYLOAD_DIR}"

    cp "${SO_FILE}"                   "${PAYLOAD_DIR}/libpdfium.so"
    # Component build may also emit sibling shared libs libpdfium.so links
    # against (found at runtime via $ORIGIN rpath); stage them alongside it.
    find "${BUILD_DIR}" -maxdepth 1 -name "*.so" ! -name "libpdfium.so" \
        -exec cp {} "${PAYLOAD_DIR}/" \;
    cp "${SCRIPT_DIR}/__init__.py"    "${PAYLOAD_DIR}/__init__.py"
    cp "${SCRIPT_DIR}/setup.py"       "${SOURCE_DIR}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${SOURCE_DIR}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${SOURCE_DIR}/MANIFEST.in"

    log_info "Building pdfium wheel..."
    export PDFIUM_VERSION="${PKG_VER}"
    (
        cd "${SOURCE_DIR}"
        python -m build --wheel --no-isolation
    )

    log_info "Wheel built:"
    ls -lh "${SOURCE_DIR}/dist/"
}

custom_test_command() {
    log_info "Running pdfium wheel smoke test..."
    # Run from a scratch copy: the sidecar __init__.py next to pdfium_smoke.py
    # would otherwise make pytest treat this dir as a 'pdfium' package and
    # shadow the installed wheel.
    local TEST_DIR
    TEST_DIR="$(mktemp -d)"
    cp "${SCRIPT_DIR}/pdfium_smoke.py" "${TEST_DIR}/"
    local RC=0
    (cd "${TEST_DIR}" && PDFIUM_EXPECTED_VERSION="${PKG_VER}" \
        python -m pytest -v -p no:cacheprovider pdfium_smoke.py) || RC=$?
    rm -rf "${TEST_DIR}"
    return ${RC}
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
