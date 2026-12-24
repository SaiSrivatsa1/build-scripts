from setuptools import setup

setup(
    name="libopenblas",
    version="@VERSION@",
    packages=["libopenblas"],
    package_data={"libopenblas": ["**/*"]},
    include_package_data=True,
    license_files=["libopenblas/LICENSE"],
)
