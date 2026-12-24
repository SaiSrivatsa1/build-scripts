from setuptools import setup

setup(
    name="simdjson",
    version="@VERSION@",
    description="simdjson C++ library, installed prefix packaged as a wheel",
    url="https://github.com/simdjson/simdjson",
    license="Apache-2.0",
    license_files=["LICENSE"],
    packages=["simdjson"],
    package_data={"simdjson": ["**/*"]},
    include_package_data=True,
    zip_safe=False,
)
