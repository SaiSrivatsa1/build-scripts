from setuptools import setup, find_packages
from setuptools.command.install import install
import os
from shutil import copytree

class InstallWithLibs(install):
    def run(self):
        install.run(self)
        lib_src = os.path.join(os.path.dirname(__file__), "hdf5")
        lib_dst = os.path.join(self.install_lib, "hdf5")
        copytree(lib_src, lib_dst, dirs_exist_ok=True)

setup(
    name="hdf5",
    version="@VERSION@",
    packages=find_packages(),
    include_package_data=True,
    cmdclass={"install": InstallWithLibs},
)
