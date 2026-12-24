"""aws-crt-cpp: Python package bundling the aws-crt-cpp C++ library."""
from importlib.metadata import version as _version

__version__ = _version(__name__.replace("_", "-"))
del _version
