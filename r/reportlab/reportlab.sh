#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : reportlab
# Version       : 4.0.9
# Source repo   : https://github.com/MrBitBucket/reportlab-mirror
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
#   - reportlab is a pure Python library (PyPI: reportlab) for creating
#     complex, data-driven PDF documents and custom vector graphics. It
#     provides a low-level canvas API and a high-level automatic layout
#     engine (PLATYPUS) for text, tables, and images.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Runtime deps: pillow>=9.0.0, chardet.
#   - Tests: tests/runAll.py → 383 tests ran on Python 3.11 and 3.12.
#   - Upstream mirror stopped creating git tags after 3.5.0; release 4.0.9
#     corresponds to commit 8cf8d270dc8ee255d1f90602edacf80705ae5d49.
#   - Tracking issue: LOZPY-541
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="reportlab"
PACKAGE_VERSION="${1:-4.0.9}"
PACKAGE_URL="https://github.com/MrBitBucket/reportlab-mirror"
NOARCH="true"

# =============================================================================
# CALLBACK: pre_clone
# Upstream mirror stopped creating git tags after 3.5.0; map version 4.0.9 to
# commit 8cf8d270dc8ee255d1f90602edacf80705ae5d49 prior to git checkout.
# =============================================================================
pre_clone() {
    if [[ "${PACKAGE_VERSION}" == "4.0.9" || "${PACKAGE_VERSION}" == "v4.0.9" ]]; then
        PACKAGE_VERSION="8cf8d270dc8ee255d1f90602edacf80705ae5d49"
    fi
}

# =============================================================================
# CALLBACK: post_clone
# Restores semantic version so PyPI install and summary table report 4.0.9
# =============================================================================
post_clone() {
    PACKAGE_VERSION="4.0.9"
}

# =============================================================================
# REQUIRED: Dependencies
# libtiff-devel is required for Pillow to build the libtiff decoder for TIFF tests
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip libtiff-devel libjpeg-turbo-devel gcc"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv libtiff-dev libjpeg-dev gcc"
SLES_DEP_PKGS="git python3 python3-devel python3-pip libtiff-devel libjpeg8-devel gcc"

# =============================================================================
# CALLBACK: pre_build
# Installs build backend before python -m build runs.
# =============================================================================
pre_build() {
    log_info "Installing build backend..."
    pip install "setuptools>=60,<80" wheel build
}

# =============================================================================
# CALLBACK: custom_test_command
# Runs the upstream test suite via tests/runAll.py.
# Expected results: 383 tests ran on Python 3.11 and 3.12.
# =============================================================================
custom_test_command() {
    log_info "Installing test dependencies..."
    pip install pytest chardet
    pip install "pillow>=9.0.0" --no-cache-dir --force-reinstall

    # Python 3.14 compatibility: ast.Str, ast.Num, ast.Bytes were removed in 3.14.
    # Directly patch reportlab/lib/rl_safe_eval.py on disk (both installed package and local source)
    python -c '
import ast
if not hasattr(ast, "Str"):
    import os

    shim = """import sys, os, ast, re, weakref, time, copy, math, types
if not hasattr(ast, "Str"):
    class _StrMeta(type):
        def __instancecheck__(cls, instance):
            return isinstance(instance, ast.Constant) and isinstance(instance.value, str)
    class Str(ast.Constant, metaclass=_StrMeta):
        def __new__(cls, s=""):
            return ast.Constant(value=s)
    class _BytesMeta(type):
        def __instancecheck__(cls, instance):
            return isinstance(instance, ast.Constant) and isinstance(instance.value, (bytes, bytearray))
    class Bytes(ast.Constant, metaclass=_BytesMeta):
        def __new__(cls, b=b""):
            return ast.Constant(value=b)
    class _NumMeta(type):
        def __instancecheck__(cls, instance):
            return isinstance(instance, ast.Constant) and isinstance(instance.value, (int, float, complex)) and not isinstance(instance.value, bool)
    class Num(ast.Constant, metaclass=_NumMeta):
        def __new__(cls, n=0):
            return ast.Constant(value=n)
    class _NameConstantMeta(type):
        def __instancecheck__(cls, instance):
            return isinstance(instance, ast.Constant) and (instance.value is True or instance.value is False or instance.value is None)
    class NameConstant(ast.Constant, metaclass=_NameConstantMeta):
        def __new__(cls, val=None):
            return ast.Constant(value=val)
    class _EllipsisMeta(type):
        def __instancecheck__(cls, instance):
            return isinstance(instance, ast.Constant) and instance.value is ...
    class Ellipsis(ast.Constant, metaclass=_EllipsisMeta):
        def __new__(cls):
            return ast.Constant(value=...)
    ast.Str = Str
    ast.Bytes = Bytes
    ast.Num = Num
    ast.NameConstant = NameConstant
    ast.Ellipsis = Ellipsis
    if not hasattr(ast.Constant, "s"):
        ast.Constant.s = property(lambda self: self.value if isinstance(self.value, (str, bytes)) else None)
    if not hasattr(ast.Constant, "n"):
        ast.Constant.n = property(lambda self: self.value if isinstance(self.value, (int, float, complex)) and not isinstance(self.value, bool) else None)
"""
    target = "import sys, os, ast, re, weakref, time, copy, math, types"

    # 1. Patch the installed reportlab in site-packages
    try:
        import reportlab.lib.rl_safe_eval as m
        path = m.__file__
        if os.path.isfile(path):
            with open(path, "r") as f:
                content = f.read()
            if target in content and "class _StrMeta" not in content:
                with open(path, "w") as f:
                    f.write(content.replace(target, shim, 1))
                print(f"[INFO] Patched installed {path} for Python 3.14 ast compatibility")
    except Exception as e:
        print(f"[WARN] Could not patch installed rl_safe_eval: {e}")

    # 2. Patch source files in workspace if present
    for p in ["src/reportlab/lib/rl_safe_eval.py"]:
        if os.path.isfile(p):
            with open(p, "r") as f:
                content = f.read()
            if target in content and "class _StrMeta" not in content:
                with open(p, "w") as f:
                    f.write(content.replace(target, shim, 1))
                print(f"[INFO] Patched {p} for Python 3.14 ast compatibility")
'

    log_info "Running reportlab test suite..."
    cd tests
    if ! python runAll.py; then
        cd ..
        echo "------------------${PACKAGE_NAME}:Test_fails-------------------------------------"
        return 1
    fi
    cd ..

    log_info "reportlab test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"