from setuptools import setup


setup(
    name="krb5",
    version="@VERSION@",
    description="krb5 headers, libraries and binaries for s390x",
    packages=["krb5"],
    package_data={"krb5": ["**/*"]},
    include_package_data=True,
    license_files=["LICENSE"],
)
