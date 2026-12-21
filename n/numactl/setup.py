"""Packaging for the native numactl payload; never label ELF files as noarch."""

from pathlib import Path
import re

from setuptools import Distribution, setup
from wheel.bdist_wheel import bdist_wheel


class BinaryDistribution(Distribution):
    def has_ext_modules(self):
        # Put the native payload in platlib, not the wheel's .data/purelib tree.
        return True


class PlatformWheel(bdist_wheel):
    def finalize_options(self):
        super().finalize_options()
        self.root_is_pure = False

    def get_tag(self):
        # The payload contains no CPython extensions, but is Linux/CPU-specific.
        _, _, platform = super().get_tag()
        return "py3", "none", platform


version = re.search(
    r'__version__ = "([^"]+)"', (Path(__file__).parent / "python_package/numactl/__init__.py").read_text()
)[1]

setup(
    name="numactl",
    version=version,
    description="Native numactl tools, libnuma and headers",
    package_dir={"": "python_package"},
    packages=["numactl"],
    include_package_data=True,
    license_files=["LICENSE.GPL2", "LICENSE.LGPL2.1"],
    distclass=BinaryDistribution,
    cmdclass={"bdist_wheel": PlatformWheel},
)