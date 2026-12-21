"""Python SWIG extension for the RHash C library."""
import os
from setuptools import setup, Extension
from setuptools.command.build_ext import build_ext as _build_ext

RHASH_PREFIX = os.environ.get("RHASH_PREFIX", "/tmp/rhash-install")
PKG_VER = os.environ["RHASH_VERSION"]


class build_ext(_build_ext):
    def build_extensions(self):
        for ext in self.extensions:
            ext.extra_compile_args = ["-std=c99"]
        _build_ext.build_extensions(self)


rhash_module = Extension(
    name="rhash._rhash",
    sources=["rhash.i"],
    swig_opts=["-python", "-I../../librhash"],
    include_dirs=["../../librhash", f"{RHASH_PREFIX}/include"],
    libraries=["rhash"],
    library_dirs=[f"{RHASH_PREFIX}/lib"],
    extra_link_args=[f"-Wl,-rpath,{RHASH_PREFIX}/lib"],
)

setup(
    name="rhash_rhash",
    version=PKG_VER,
    author="RHash Developers",
    author_email="rhash.project@gmail.com",
    description="Python bindings for the RHash C library (Recursive Hasher)",
    url="https://github.com/rhash/RHash",
    packages=["rhash"],
    ext_modules=[rhash_module],
    cmdclass={"build_ext": build_ext},
    zip_safe=False,
    python_requires=">=3.10",
    classifiers=[
        "Development Status :: 5 - Production/Stable",
        "Programming Language :: Python :: 3",
        "Programming Language :: C",
        "Topic :: Security :: Cryptography",
    ],
)
