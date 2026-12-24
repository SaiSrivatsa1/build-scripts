from setuptools import setup
from setuptools.dist import Distribution


class BinaryDistribution(Distribution):
    def has_ext_modules(self):
        return True


setup(
    name="aom",
    version="@VERSION@",
    description="AV1 codec library (libaom) from the Alliance for Open Media",
    license_files=["LICENSE"],
    packages=["aom"],
    package_data={"aom": ["**/*"]},
    include_package_data=True,
    distclass=BinaryDistribution,
)
