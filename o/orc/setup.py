from setuptools import setup, find_packages

setup(
    name="orc",
    version="@VERSION@",
    packages=find_packages(),
    package_data={"orc": ["**/*"]},
    include_package_data=True,
    license_files=["LICENSE"],
)
