from setuptools import setup, find_packages
from setuptools.command.install import install
import os
from shutil import copytree


class InstallWithLibs(install):
    def run(self):
        install.run(self)
        pkg = "libllvm"
        lib_src = os.path.join(os.path.dirname(__file__), pkg)
        lib_dst = os.path.join(self.install_lib, pkg)
        copytree(lib_src, lib_dst, dirs_exist_ok=True)


setup(
    name="libllvm",
    version="@VERSION@",
    packages=find_packages(),
    include_package_data=True,
    package_data={"libllvm": ["**/*", "LICENSE"]},
    cmdclass={"install": InstallWithLibs},
)
