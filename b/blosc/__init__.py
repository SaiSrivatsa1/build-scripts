"""blosc: Python package bundling the blosc (c-blosc) C library."""
from importlib.metadata import version as _version

__version__ = _version(__name__)
del _version
