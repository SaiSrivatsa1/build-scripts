from setuptools import setup

setup(
    name="zxing_cpp",
    version="@VERSION@",
    packages=["zxing_cpp"],
    package_data={"zxing_cpp": ["**/*"]},
    include_package_data=True,
)
