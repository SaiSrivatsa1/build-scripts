from setuptools import setup, find_packages

setup(
    name="s2n-tls",
    version="@VERSION@",
    packages=find_packages(),
    package_data={"s2n_tls": ["**/*"]},
    include_package_data=True,
)
