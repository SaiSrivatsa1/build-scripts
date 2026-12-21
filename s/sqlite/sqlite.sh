#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : sqlite
# Version       : version-3.45.3
# Source repo   : https://github.com/sqlite/sqlite
# Tested on     : UBI 9.6
# Language      : Python
# Script License: Public Domain (Blessing)
# Maintainer    : Purva
#
# Notes:
#   - Tier 0 artifact (no artifact dependencies)
#   - SQLite's canonical source is a Fossil repository at sqlite.org/src;
#     this GitHub repo is an unofficial mirror. Tags use "version-X.Y.Z",
#     not "vX.Y.Z". The project asks that the "official name" (a Fossil
#     check-in hash), not the git tag, be used when referring to a build --
#     noted here for anyone auditing this script later.
#   - Build is NOT a simple CMake configure: this repo ships the split
#     source tree, and building the single-file "amalgamation" (sqlite3.c/
#     sqlite3.h) requires running the project's own ./configure and
#     make sqlite3.c first, then compiling that amalgamation into a
#     shared library. This is the officially recommended way to build
#     SQLite (runs ~5% faster than compiling the split sources directly).
#   - Wrapped as a Python wheel following the cfitsio.sh pattern (a C
#     library with no native Python bindings, packaged so it's importable
#     and its files are installed under site-packages).
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="sqlite"
PACKAGE_VERSION="version-3.45.3"
PACKAGE_URL="https://github.com/sqlite/sqlite"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="sqlite"

# =============================================================================
# REQUIRED: Dependencies
# SQLite's makefiles rely on Tcl for code generation (see project docs);
# readline/ncurses are needed for the sqlite3 shell.
# =============================================================================
RH_DEP_PKGS="gcc gcc-c++ make tcl readline-devel ncurses-devel python3-devel python3-pip"
DEB_DEP_PKGS="gcc g++ make tcl-dev libreadline-dev libncurses-dev python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="gcc gcc-c++ make tcl-devel readline-devel ncurses-devel python3-devel python3-pip"

# =============================================================================
# Build Configuration
# =============================================================================
LICENSE_SPDX="blessing"

# SQLite is a pure C library with no Python bindings/packaging in its repo
# (no setup.py or pyproject.toml) — skipping the generic pip-install test step.
# This is a wheel-wrapping build (see custom_install), so there's no upstream
# Python test suite to run either way.
SKIP_TESTS="true"

# =============================================================================
# custom_install: Build the SQLite amalgamation, then wrap it as a Python wheel
# =============================================================================
custom_install() {
    local ARTIFACT_DIR
    ARTIFACT_DIR="$(artifact_dir "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}")"

    if [[ -f "${ARTIFACT_DIR}/env.sh" ]]; then
        log_info "Artifact already exists at ${ARTIFACT_DIR}"
        return 0
    fi

    pip install --upgrade wheel build setuptools

    log_info "Configuring SQLite build tree..."
    ./configure

    log_info "Generating the SQLite amalgamation (sqlite3.c/sqlite3.h)..."
    make sqlite3.c

    log_info "Building SQLite shared library from the amalgamation..."
    mkdir -p "${ARTIFACT_DIR}/lib" "${ARTIFACT_DIR}/include" "${ARTIFACT_DIR}/bin"

    gcc -shared -fPIC -O2 \
        -DSQLITE_ENABLE_FTS5 \
        -DSQLITE_ENABLE_JSON1 \
        -DSQLITE_ENABLE_RTREE \
        -o "${ARTIFACT_DIR}/lib/libsqlite3.so.0.8.6" \
        sqlite3.c -lpthread -ldl -lm

    ln -sf libsqlite3.so.0.8.6 "${ARTIFACT_DIR}/lib/libsqlite3.so.0"
    ln -sf libsqlite3.so.0 "${ARTIFACT_DIR}/lib/libsqlite3.so"

    gcc -O2 -o "${ARTIFACT_DIR}/bin/sqlite3" shell.c sqlite3.c -lpthread -ldl -lm

    cp sqlite3.h "${ARTIFACT_DIR}/include/"
    cp sqlite3ext.h "${ARTIFACT_DIR}/include/" 2>/dev/null || true

    log_info "SQLite amalgamation built and installed to ${ARTIFACT_DIR}"

    # =========================================================================
    # Wrap the installed library as a Python wheel
    # =========================================================================
    # Strip the 'version-' tag prefix to get a valid Python package version
    # (e.g. version-3.45.3 -> 3.45.3)
    local PKG_VERSION_CLEAN="${PACKAGE_VERSION#version-}"

    local PYTHON_PKG_DIR="${SCRIPT_DIR}/python_pkg"
    rm -rf "${PYTHON_PKG_DIR}"
    mkdir -p "${PYTHON_PKG_DIR}/${PACKAGE_NAME}"

    # Copy installed library tree into the Python package directory
    cp -r "${ARTIFACT_DIR}/." "${PYTHON_PKG_DIR}/${PACKAGE_NAME}/"

    # Python package init -- expose __version__ for easy verification
    cat > "${PYTHON_PKG_DIR}/${PACKAGE_NAME}/__init__.py" << EOF
__version__ = "${PKG_VERSION_CLEAN}"
EOF

    # Copy license (SQLite's LICENSE.md is the public-domain "blessing")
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

    # Copy the wheel into dist/ in the source tree so the template's
    # wheel-processing logic (auditwheel, SBOM) can pick it up
    mkdir -p "${OLDPWD}/dist"
    cp dist/*.whl "${OLDPWD}/dist/"
    cd "${OLDPWD}"

    # Install the wheel so tests can import sqlite and resolve library paths
    pip install "${PYTHON_PKG_DIR}/dist/"*.whl

    local SQLITE_BASE
    SQLITE_BASE="$(python3 -c "import sqlite, os; print(os.path.dirname(sqlite.__file__))")"
    export LD_LIBRARY_PATH="${SQLITE_BASE}/lib:${LD_LIBRARY_PATH:-}"
    export PATH="${SQLITE_BASE}/bin:${PATH}"

    # =========================================================================
    # Generate env.sh for downstream artifact consumers
    # =========================================================================
    cat > "${ARTIFACT_DIR}/env.sh" << INNER_EOF
# sqlite ${PACKAGE_VERSION} environment
export SQLITE_PREFIX="${ARTIFACT_DIR}"
export PATH="${ARTIFACT_DIR}/bin:\${PATH}"
export LD_LIBRARY_PATH="${ARTIFACT_DIR}/lib:\${LD_LIBRARY_PATH:-}"
export CPATH="${ARTIFACT_DIR}/include:\${CPATH:-}"
INNER_EOF

    generate_artifact_manifest "${ARTIFACT_DIR}" \
        "${PROVIDES_ARTIFACT}" "${PACKAGE_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    log_info "sqlite installed to ${ARTIFACT_DIR}"
}

# =============================================================================
# Execute the build (invokes the Python template)
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
