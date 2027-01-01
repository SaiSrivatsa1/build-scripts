from setuptools import setup, find_packages
from setuptools.command.install import install
import os
from shutil import copytree

class InstallWithLibs(install):
    def run(self):
        install.run(self)
        lib_src = os.path.join(os.path.dirname(__file__), "fmt")
        lib_dst = os.path.join(self.install_lib, "fmt")
        copytree(lib_src, lib_dst, dirs_exist_ok=True)

setup(
    name="fmt",
    version=os.environ["WRAPPER_PACKAGE_VERSION"],
    packages=find_packages(),
    include_package_data=True,
    license_files=["LICENSE"],
    cmdclass={"install": InstallWithLibs},
)
