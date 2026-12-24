"""aws-sdk-cpp: Python package bundling the aws-sdk-cpp C++ library and its aws-c-* dependencies."""
from importlib.metadata import version as _version

__version__ = _version(__name__.replace("_", "-"))
del _version
