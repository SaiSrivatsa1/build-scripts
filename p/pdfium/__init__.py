"""pdfium: Python package bundling the PDFium (chromium/pdfium) C++ shared library."""
from importlib.metadata import version as _version

__version__ = _version(__name__)
del _version
