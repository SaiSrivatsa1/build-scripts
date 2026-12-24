from setuptools import setup, find_packages

setup(
    name="openjpeg",
    version="@VERSION@",
    packages=find_packages(),
    package_data={"openjpeg": ["**/*"]},
    include_package_data=True,
    license_files=["LICENSE"],
)
