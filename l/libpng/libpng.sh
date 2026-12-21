#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : libpng
# Version       : v1.6.39
# Source repo   : https://github.com/pnggroup/libpng
# Tested on     : UBI 9.6
# Language      : Python
# Script License: libpng-2.0
# Maintainer    : Purva
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - C library with CMake build at repo root
#   - Requires zlib (zlib-devel from system packages)
#   - Wrapped as a Python wheel following the cfitsio.sh pattern (a C library
#     with no native Python bindings, packaged so it's importable and its
#     files are installed under site-packages)
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="libpng"
PACKAGE_VERSION="v1.6.39"
PACKAGE_URL="https://github.com/pnggroup/libpng"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="libpng"

# libpng is a C library wrapped as a wheel; the repo has no Python test suite
SKIP_TESTS="true"

# =============================================================================
# REQUIRED: Dependencies (zlib is required by libpng)
# =============================================================================
RH_DEP_PKGS="cmake gcc gcc-c++ make zlib-devel python3-devel python3-pip"
DEB_DEP_PKGS="cmake gcc g++ make zlib1g-dev python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="cmake gcc gcc-c++ make zlib-devel python3-devel python3-pip"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="libpng-2.0"

# =============================================================================
# custom_install: Build C library via CMake, then wrap as a Python wheel
# =============================================================================
custom_install() {
    local ARTIFACT_DIR
    ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${ARTIFACT_DIR}"
        return 0
    fi

    pip install --upgrade wheel build setuptools

    log_info "Building libpng C library..."

    cmake -S . -B build \
        -DCMAKE_INSTALL_PREFIX="${ARTIFACT_DIR}" \
        -DCMAKE_BUILD_TYPE=Release \
        -DPNG_SHARED=ON \
        -DPNG_STATIC=ON \
        -DPNG_TESTS=OFF

    cmake --build build -j"$(nproc)"
    cmake --install build

    log_info "libpng C library installed to ${ARTIFACT_DIR}"

    # =========================================================================
    # Wrap the installed library as a Python wheel
    # =========================================================================
    # Strip the 'v' tag prefix to get a valid Python package version
    # (e.g. v1.6.39 -> 1.6.39)
    local PKG_VERSION_CLEAN="${PACKAGE_VERSION#v}"

    local PYTHON_PKG_DIR="${PWD}/python_pkg"
    rm -rf "${PYTHON_PKG_DIR}"
    mkdir -p "${PYTHON_PKG_DIR}/${PACKAGE_NAME}"

    # Copy installed library tree into the Python package directory
    cp -r "${ARTIFACT_DIR}/." "${PYTHON_PKG_DIR}/${PACKAGE_NAME}/"

    # Python package init -- expose __version__ for easy verification
    cat > "${PYTHON_PKG_DIR}/${PACKAGE_NAME}/__init__.py" << EOF
__version__ = "${PKG_VERSION_CLEAN}"
EOF

    # Copy license
    if [[ -f "${SCRIPT_DIR}/LICENSE" ]]; then
        cp "${SCRIPT_DIR}/LICENSE" "${PYTHON_PKG_DIR}/LICENSE"
    fi

    log_info "Generating Python packaging files..."

    # setup.py -- copies library tree into site-packages on install
    cat > "${PYTHON_PKG_DIR}/setup.py" << EOF
from setuptools import setup, find_packages
from setuptools.command.install import install
import os
from shutil import copytree

class InstallWithLibs(install):
    def run(self):
        install.run(self)
        lib_src = os.path.join(os.path.dirname(__file__), "${PACKAGE_NAME}")
        lib_dst = os.path.join(self.install_lib, "${PACKAGE_NAME}")
        copytree(lib_src, lib_dst, dirs_exist_ok=True)

setup(
    name="${PACKAGE_NAME}",
    version="${PKG_VERSION_CLEAN}",
    packages=find_packages(),
    include_package_data=True,
    cmdclass={"install": InstallWithLibs},
)
EOF

    cat > "${PYTHON_PKG_DIR}/pyproject.toml" << EOF
[build-system]
requires = ["setuptools", "wheel"]
build-backend = "setuptools.build_meta"
EOF

    cat > "${PYTHON_PKG_DIR}/MANIFEST.in" << EOF
recursive-include ${PACKAGE_NAME} *
EOF

    log_info "Building Python wheel..."
    cd "${PYTHON_PKG_DIR}"
    python setup.py bdist_wheel
    ls dist/*.whl > /dev/null || { echo "ERROR: wheel build produced no .whl" >&2; exit 1; }

    # Copy the wheel into dist/ in the source tree so the template's
    # wheel-processing logic (auditwheel, SBOM) can pick it up
    mkdir -p "${OLDPWD}/dist"
    cp dist/*.whl "${OLDPWD}/dist/"
    cd "${OLDPWD}"

    # Install the wheel so tests can import libpng and resolve library paths
    pip install "${PYTHON_PKG_DIR}/dist/"*.whl

    local LIBPNG_BASE
    LIBPNG_BASE="$(python3 -c "import libpng, os; print(os.path.dirname(libpng.__file__))")"
    export LD_LIBRARY_PATH="${LIBPNG_BASE}/lib64:${LIBPNG_BASE}/lib:${LD_LIBRARY_PATH:-}"
    export PKG_CONFIG_PATH="${LIBPNG_BASE}/lib64/pkgconfig:${LIBPNG_BASE}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"

    # =========================================================================
    # Generate env.sh for downstream artifact consumers
    # =========================================================================
    cat > "${ARTIFACT_DIR}/env.sh" << INNER_EOF
# libpng ${PACKAGE_VERSION} environment
export LIBPNG_PREFIX="${ARTIFACT_DIR}"
export LD_LIBRARY_PATH="${ARTIFACT_DIR}/lib64:${ARTIFACT_DIR}/lib:\${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${ARTIFACT_DIR}/lib64/pkgconfig:${ARTIFACT_DIR}/lib/pkgconfig:\${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${ARTIFACT_DIR}:\${CMAKE_PREFIX_PATH:-}"
INNER_EOF

    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    log_info "libpng installed to ${ARTIFACT_DIR}"
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
