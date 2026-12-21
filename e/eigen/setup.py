from setuptools import setup

setup(
    name="eigen",
    version="@VERSION@",
    description="Eigen: C++ template library for linear algebra",
    url="https://gitlab.com/libeigen/eigen",
    license="MPL-2.0",
    license_files=["LICENSE"],
    packages=["eigen"],
    package_data={"eigen": ["**/*"]},
    include_package_data=True,
    zip_safe=False,
)
