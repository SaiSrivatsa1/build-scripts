# This conftest.py prevents pytest from treating the aws-sdk-cpp script
# directory as a Python package (which would cause it to import __init__.py
# with __name__ = "--init--", breaking importlib.metadata.version()).
# importlib mode imports each test file as a standalone top-level module.
collect_ignore = ["__init__.py", "setup.py"]
