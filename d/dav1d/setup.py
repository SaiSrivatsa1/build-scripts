from setuptools import setup, find_packages

setup(
    name="dav1d",
    version="@VERSION@",
    packages=find_packages(),
    package_data={"dav1d": ["**/*"]},
    include_package_data=True,
    license_files=["LICENSE"],
)
