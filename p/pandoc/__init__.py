import os, sys

__version__ = "@VERSION@"


def binary_path():
    return os.path.join(os.path.dirname(__file__), "bin", "pandoc")


def main():
    os.execv(binary_path(), ["pandoc", *sys.argv[1:]])
