from setuptools import find_packages, setup

setup(
    name="libtasn1",
    version="@VERSION@",
    packages=find_packages(),
    package_data={"libtasn1": ["**/*"]},
    include_package_data=True,
    license_files=["LICENSE"],
)
