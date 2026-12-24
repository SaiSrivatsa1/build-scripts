#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : scikit-image
# Version       : v0.25.2
# Source repo   : https://github.com/scikit-image/scikit-image
# Tested on     : UBI:9.8
# Language      : Python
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
#   - Meson/Cython-based native extension wheel; build-system requires installed in pre_build()
#   - [build-system].requires: meson-python, Cython, pythran, lazy_loader, numpy>=2.0
#   - Template runs python -m build --no-isolation and pytest by default
#   - Cython-based Python library from scikit-image
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="scikit-image"
PACKAGE_VERSION="${1:-v0.25.2}"
PACKAGE_URL="https://github.com/scikit-image/scikit-image"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# OPTIONAL: Build configuration
# skimage/meson.build hands numpy.get_include() and the pythran package dir to
# include_directories(); meson rejects absolute paths inside the source tree, and
# .venv-build lives in the checkout. Copies under ${HOME} supplied via a Meson
# native file make both resolve outside the source tree.
BUILD_PYPATH="${HOME}/skimage-buildpath"

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    # pythran==0.17.0 crashes with KeyError: 'sep' on numpy>=2.5 (kwonlyargs without defaults);
    # fixed in 0.18.1 which still emits -std=c++14 code compatible with this project
    # numpy<2.5: its np.fix / shape-assignment deprecations fail the strict-warnings tests of v0.25.2
    pip install "meson-python>=0.16" "meson>=1.1.0" "Cython>=3.0.8" "pythran==0.18.1" "lazy_loader>=0.4" "numpy>=2.0,<2.5" "ninja>=1.8.2" || return 1

    # Copy numpy and pythran to a location outside the checkout so that meson doesn't
    # reject their include/package paths for being inside the source tree.
    local site_pkg np_inc pythran_dir
    site_pkg=$(python3 -c "import numpy; import os; print(os.path.dirname(os.path.dirname(numpy.__file__)))") || return 1
    mkdir -p "${BUILD_PYPATH}"
    cp -rf "${site_pkg}"/numpy* "${BUILD_PYPATH}/" || return 1
    cp -rf "${site_pkg}"/pythran* "${BUILD_PYPATH}/" || return 1

    np_inc=$(python3 -c "import sys; sys.path.insert(0, '${BUILD_PYPATH}'); import numpy; print(numpy.get_include())") || return 1
    pythran_dir="${BUILD_PYPATH}/pythran"
    printf "[properties]\nnumpy-include-dir = '%s'\npythran-include-dir = '%s'\n" "${np_inc}" "${pythran_dir}" > "${BUILD_PYPATH}/native.ini"
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    python -m build --no-isolation --wheel -Csetup-args="--native-file=${BUILD_PYPATH}/native.ini" . || return 1
}

# CALLBACK: pre_test: installs test prerequisites
pre_test() {
    # Same cap as pre_build(); otherwise installing the wheel resolves numpy to 2.5.x.
    # pillow==11.2.1: 13.0.0 cannot write mode I as PNG; 11.3.0 still warns "Saving I mode images as PNG is deprecated",
    # which fails test_pil.py::test_imsave_filelike and test_all_mono (pil_plugin.py:261 saves mode I).
    pip install "numpy>=2.0,<2.5" "pillow==11.2.1" || return 1
}

# CALLBACK: custom_test_command
#   Upstream tests the installed wheel (wheels-recipe.yaml: `pytest --pyargs skimage`).
# Run from outside the checkout: its skimage/ has no compiled extensions and would
# otherwise be collected instead of the wheel.
# Single-threaded BLAS: graph/tests/test_rag.py::test_reproducibility runs eigsh (ARPACK) on
# near-degenerate eigenvalues, and multithreaded BLAS reductions make identical seeded runs differ.
custom_test_command() {
    # https://github.com/scikit-image/scikit-image/issues/6532: test_reproducibility fails on multiple platforms (reproduces on x86_64) due to ARPACK non-determinism with near-degenerate eigenvalues
    ( cd "${HOME}" && OPENBLAS_NUM_THREADS=1 OMP_NUM_THREADS=1 pytest --pyargs skimage --deselect=graph/tests/test_rag.py::test_reproducibility )
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
