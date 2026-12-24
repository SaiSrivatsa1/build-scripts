from setuptools import setup

setup(
    name="zopfli",
    version="@VERSION@",
    description="Zopfli compression library and tools built for s390x",
    license_files=["LICENSE", "COPYING"],
    packages=["zopfli"],
    package_data={"zopfli": ["**/*"]},
    include_package_data=True,
)
