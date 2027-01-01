#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : scikit-learn
# Version       : 1.6.1
# Source repo   : https://github.com/scikit-learn/scikit-learn
# Tested on     : UBI:9.6
# Language      : Python/Cython/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
# -----------------------------------------------------------------------------
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="scikit-learn"
PACKAGE_VERSION="${1:-1.6.1}"
PACKAGE_URL="https://github.com/scikit-learn/scikit-learn.git"
CLONE_DIR="scikit-learn"
PYPI_NAME="scikit-learn"
# UBI supplies BLAS/LAPACK through openblas-devel, not lapack-devel.
RH_DEP_PKGS="git gcc gcc-c++ gcc-gfortran make ninja-build pkgconfig python3-devel python3-pip openblas-devel"
DEB_DEP_PKGS="git gcc g++ gfortran make python3-dev python3-pip python3-venv libopenblas-dev liblapack-dev"
SLES_DEP_PKGS="git gcc gcc-c++ gcc-fortran make python3-devel python3-pip openblas-devel lapack-devel"
LICENSE_SPDX="BSD-3-Clause"
SETUPTOOLS_VERSION=">=77,<81"
pre_build() {
    export CMAKE_BUILD_PARALLEL_LEVEL="${CMAKE_BUILD_PARALLEL_LEVEL:-2}"
    export MAKEFLAGS="-j${CMAKE_BUILD_PARALLEL_LEVEL}"
    export OPENBLAS_NUM_THREADS=2 OMP_NUM_THREADS=2
    SKLEARN_DEP_WHEELS="${PWD}/.dependency-wheels"
    mkdir -p "${SKLEARN_DEP_WHEELS}" || return 1
    # Pin releases supporting the target interpreter. Install build tools first
    # and disable isolation to avoid recursively rebuilding NumPy for SciPy.
    local numpy_version scipy_version
    case "${PYTHON_VERSION:-$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')}" in
        3.10) numpy_version=2.2.6; scipy_version=1.15.3 ;;
        *) numpy_version=2.3.5; scipy_version=1.16.3 ;;
    esac
    python -m pip install 'meson>=1.6,<2' 'meson-python>=0.18,<0.20' \
        'Cython>=3.1,<3.2' 'pythran>=0.18,<0.19' 'pybind11==3.0.1' ninja \
        'joblib>=1.4,<2' 'threadpoolctl>=3.1,<4' || return 1
    local dependency
    for dependency in "numpy==${numpy_version}" "scipy==${scipy_version}"; do
        python -m pip wheel -v --no-build-isolation --no-deps \
            -Ccompile-args="-j${CMAKE_BUILD_PARALLEL_LEVEL}" \
            --wheel-dir "${SKLEARN_DEP_WHEELS}" "${dependency}" || return 1
        python -m pip install --no-index --no-deps \
            --find-links "${SKLEARN_DEP_WHEELS}" "${dependency}" || return 1
    done
}
custom_install() {
    # Build only the wheel, not an unnecessary sdist + second wheel build.
    python -m build --wheel --no-isolation \
        -Ccompile-args="-j${CMAKE_BUILD_PARALLEL_LEVEL}"
}
pre_test() {
    # Reuse the exact dependency wheels already built for this interpreter.
    python -m pip install --no-index --no-deps \
        --find-links "${SKLEARN_DEP_WHEELS}" numpy scipy || return 1
    python -m pip install 'pytest>=8,<9' 'joblib>=1.4,<2' 'threadpoolctl>=3.1,<4'
}
custom_test_command() {
    python "${SCRIPT_DIR}/scikit_learn_smoke.py" || return 1
    python -I "${SCRIPT_DIR}/scikit_learn_tests.py" "${PWD}" "${OUTPUT_DIR}" "${PACKAGE_VERSION}"
}
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
