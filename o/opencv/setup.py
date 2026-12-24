from setuptools import setup

setup(
    name="opencv",
    version="@VERSION@",
    packages=["opencv"],
    package_data={"opencv": ["**/*"]},
    include_package_data=True,
    license_files=["LICENSE"],
)
