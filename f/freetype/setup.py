import os
import re
from pathlib import Path
from setuptools import setup, find_packages
from setuptools.command.install import install
from shutil import copytree


class InstallWithLibs(install):
    def run(self):
        install.run(self)
        lib_src = os.path.join(os.path.dirname(__file__), "python_package", "freetype")
        lib_dst = os.path.join(self.install_lib, "freetype")
        copytree(lib_src, lib_dst, dirs_exist_ok=True)


version = "2.13.3"
init_file = Path(__file__).parent / "python_package" / "freetype" / "__init__.py"
if init_file.exists():
    match = re.search(r'__version__\s*=\s*["\']([^"\']+)["\']', init_file.read_text())
    if match:
        version = match.group(1)

setup(
    name="freetype",
    version=version,
    package_dir={"": "python_package"},
    packages=find_packages(where="python_package"),
    include_package_data=True,
    cmdclass={"install": InstallWithLibs},
)
