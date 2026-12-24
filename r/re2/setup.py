from setuptools import setup


setup(
    name="re2",
    version="@VERSION@",
    description="RE2 regular expression library",
    url="https://github.com/google/re2",
    license_files=["LICENSE"],
    packages=["re2"],
    package_data={"re2": ["**/*"]},
    include_package_data=True,
)
