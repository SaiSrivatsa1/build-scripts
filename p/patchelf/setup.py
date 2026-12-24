from setuptools import setup, find_packages

setup(
    name="patchelf",
    version="@VERSION@",
    packages=find_packages(),
    package_data={"patchelf": ["**/*"]},
    include_package_data=True,
    license_files=["LICENSE"],
)
