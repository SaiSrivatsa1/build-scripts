from setuptools import setup

setup(
    name="abseil-cpp",
    version="@VERSION@",
    description="Abseil C++ common libraries, installed prefix packaged as a wheel",
    url="https://github.com/abseil/abseil-cpp",
    license="Apache-2.0",
    license_files=["LICENSE"],
    packages=["abseil_cpp"],
    package_data={"abseil_cpp": ["**/*"]},
    include_package_data=True,
    zip_safe=False,
)
