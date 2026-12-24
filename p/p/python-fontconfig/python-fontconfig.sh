#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : python-fontconfig
# Version       : 0.5.0
# Source repo   : https://github.com/lilydjwg/python-fontconfig
# Tested on     : UBI:9.6
# Language      : Python
# Ci-Check      : True
# Script License: Apache License, Version 2 or later
# Maintainer    : Build Scripts Team <build-scripts@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - python-fontconfig provides Cython-based Python bindings for the
#     Fontconfig library (PyPI package name: fontconfig). It exposes font
#     querying and matching via the system Fontconfig C library.
#   - C extension built from source — no pre-built PyPI wheel for s390x
#     (PyPI only has fontconfig==0.1); not NOARCH.
#   - setup.py declares name='Font Config' version='0.2.0' (metadata mismatch
#     with the git tag v0.5.0). The Extension() target is 'fontconfig' so the
#     .so is correctly named fontconfig.cpython-*.so and import fontconfig works.
#     custom_install() builds and immediately installs the wheel so the test
#     phase never needs to rebuild from source.
#   - fontconfig-devel is available in UBI 9 repos and provides the required
#     headers and pkg-config file; no custom Fontconfig build is needed.
#   - Fix 1 (compile): the repo ships a pre-generated fontconfig.c built
#     against the old Python 2 Unicode C-API (PyUnicode_AS_UNICODE /
#     PyUnicode_AsUnicode). Regenerated in-place with Cython >= 3.
#   - Fix 2 (link): gcc-toolset-13's ld requires LIBCTF_1.1 from its own
#     libctf, but the system /usr/lib64/libctf.so.0 is older — bypassed by
#     prepending /usr/bin to PATH at the top of the script so system gcc is
#     used for all compiler invocations including the test-phase fallback.
#   - Fix 3 (stale .c): python -m build copies the source tree to a temp
#     sdist-extract dir before compiling. The freshly regenerated fontconfig.c
#     is never seen by the build. custom_install() uses
#     'pip wheel --no-build-isolation --no-deps -w dist .' directly in the
#     source checkout, then immediately installs the resulting wheel so the
#     test phase finds the installed package and never rebuilds from source.
#   - Tags use a "v" prefix (e.g., v0.5.0).
#   - Tests: 1 passed — a smoke test that imports fontconfig and calls
#     fontconfig.query("sans") to verify the extension loads and links
#     correctly against the system fontconfig shared library.
#   - Tracking issue: LOZPY-22
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Force system gcc — gcc-toolset-13's ld requires LIBCTF_1.1 from its own
# libctf, but the system /usr/lib64/libctf.so.0 is older. Set at top-level
# so it applies to all compiler invocations: custom_install(), the template's
# test-phase fallback pip install, and any other subprocess that calls gcc.
export PATH="/usr/bin:${PATH}"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="python-fontconfig"
PACKAGE_URL="https://github.com/lilydjwg/python-fontconfig"

# Upstream git tags are prefixed with 'v' (e.g., v0.5.0)
PACKAGE_VERSION="${1:-v0.5.0}"

# The GitHub repo is named "python-fontconfig".
CLONE_DIR="python-fontconfig"

# =============================================================================
# REQUIRED: Dependencies
# fontconfig-devel: provides fontconfig headers and pkg-config file.
# freetype-devel:   pulled in transitively by fontconfig; listed explicitly
#                   so the Cython extension can resolve freetype includes.
# =============================================================================
RH_DEP_PKGS="git gcc python3-devel python3-pip \
    fontconfig-devel freetype-devel pkg-config"

DEB_DEP_PKGS="git gcc python3-dev python3-pip python3-venv \
    libfontconfig1-dev libfreetype-dev pkg-config"

SLES_DEP_PKGS="git gcc python3-devel python3-pip \
    fontconfig-devel freetype2-devel pkg-config"

# =============================================================================
# CALLBACK: pre_clone
# Normalises PACKAGE_VERSION: upstream tags are prefixed with 'v' (e.g.,
# v0.5.0); if the caller passes "0.5.0" without the prefix, add it so
# clone_repository can resolve the correct git tag.
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" != v* ]]; then
        PACKAGE_VERSION="v${PACKAGE_VERSION}"
    fi
}

# =============================================================================
# CALLBACK: post_clone
# setup.py uses distutils (removed in Python 3.12+); patch to setuptools.
# =============================================================================
post_clone() {
    log_info "Patching setup.py: distutils → setuptools..."
    sed -i \
        's/from distutils.core import setup/from setuptools import setup/' \
        setup.py
    sed -i \
        's/from distutils.extension import Extension/from setuptools import Extension/' \
        setup.py
}

# =============================================================================
# CALLBACK: custom_install
# Regenerates fontconfig.c from fontconfig.pyx in-place with Cython >= 3,
# builds the wheel into dist/ with pip wheel --no-build-isolation --no-deps,
# then immediately installs it. Building and installing in the same step
# ensures the test phase finds the installed package and never falls back to
# rebuilding from source (which would re-encounter the gcc-toolset-13 ld issue
# if PATH were not set, and also re-hit the stale fontconfig.c problem).
# =============================================================================
custom_install() {
    local SRC_DIR
    SRC_DIR="$(pwd)"

    pip install "Cython>=3" "setuptools>=60" wheel

    # Regenerate fontconfig.c from fontconfig.pyx (shipped .c is Python 2
    # Unicode C-API: PyUnicode_AS_UNICODE / PyUnicode_AsUnicode).
    rm -f fontconfig.c
    cython -3 fontconfig.pyx

    # Copy fcmore.h to system include so the compiler can find it.
    cp fcmore.h /usr/local/include/ 2>/dev/null || true

    # Set compiler/linker flags from pkg-config.
    if pkg-config --exists fontconfig; then
        export CFLAGS="-I${SRC_DIR} $(pkg-config --cflags fontconfig) ${CFLAGS:-}"
        export LDFLAGS="$(pkg-config --libs fontconfig) ${LDFLAGS:-}"
        export LD_LIBRARY_PATH="$(pkg-config --variable=libdir fontconfig):${LD_LIBRARY_PATH:-}"
    fi

    # Build wheel into dist/ — template picks it up, runs auditwheel, copies
    # to OUTPUT_DIR. Then install immediately so the test phase finds the
    # installed package rather than rebuilding from source.
    pip wheel --no-build-isolation --no-deps -w dist .
    pip install --no-deps dist/*.whl
}

# =============================================================================
# CALLBACK: custom_test_command
# Writes a minimal smoke test and runs it via pytest.
# =============================================================================
custom_test_command() {
    cat > /tmp/test_fontconfig_smoke.py << 'PYEOF'
import fontconfig

def test_fontconfig_query():
    """Verify the fontconfig extension loads and can query system fonts."""
    result = fontconfig.query("sans")
    assert result is not None
PYEOF
    pytest /tmp/test_fontconfig_smoke.py -v
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
