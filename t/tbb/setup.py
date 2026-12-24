from setuptools import setup

setup(
    name="tbb",
    version="@VERSION@",
    description="Intel oneAPI Threading Building Blocks (oneTBB) shared libraries",
    url="https://github.com/uxlfoundation/oneTBB",
    license="Apache-2.0",
    license_files=["LICENSE"],
    packages=["tbb"],
    package_data={"tbb": ["**/*"]},
    include_package_data=True,
    zip_safe=False,
)
