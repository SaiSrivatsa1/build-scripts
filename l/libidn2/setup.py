from setuptools import setup, find_packages

setup(
    name="libidn2",
    version="@VERSION@",
    packages=find_packages(),
    package_data={"libidn2": ["**/*"]},
    include_package_data=True,
)
