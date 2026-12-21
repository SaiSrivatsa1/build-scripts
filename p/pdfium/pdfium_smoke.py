#!/usr/bin/env python3
"""Smoke-test the installed pdfium wheel (run with pytest).

The expected version is read from the PDFIUM_EXPECTED_VERSION env var,
e.g. PDFIUM_EXPECTED_VERSION=6462 python -m pytest pdfium_smoke.py
"""
import ctypes
import os
from importlib.metadata import version
from pathlib import Path

import pytest

import pdfium

EXPECTED = os.environ["PDFIUM_EXPECTED_VERSION"]
PKG_DIR = Path(pdfium.__file__).resolve().parent


def test_installed_version_matches():
    assert version("pdfium") == EXPECTED


def test_module_version_matches_metadata():
    assert pdfium.__version__ == version("pdfium")


def test_installed_under_site_packages():
    assert "site-packages" in PKG_DIR.parts, f"unexpected install path: {PKG_DIR}"


def test_shared_library_present():
    assert list(PKG_DIR.glob("libpdfium.so*")), f"libpdfium.so* not found under {PKG_DIR}"


@pytest.fixture(scope="module")
def lib():
    # Loading resolves the bundled libicuuc/libchrome_zlib/abseil via $ORIGIN rpath.
    return ctypes.CDLL(str(PKG_DIR / "libpdfium.so"))


def test_shared_library_loads(lib):
    assert lib is not None


def test_init_and_destroy_library(lib):
    lib.FPDF_InitLibrary()
    lib.FPDF_DestroyLibrary()
