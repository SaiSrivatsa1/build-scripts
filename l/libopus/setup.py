from setuptools import setup, find_packages

setup(
    name="libopus",
    version="@VERSION@",
    packages=find_packages(),
    package_data={"libopus": ["**/*"]},
    include_package_data=True,
    classifiers=[
        "Environment :: MetaData :: IBM Python Ecosystem",
    ],
)
