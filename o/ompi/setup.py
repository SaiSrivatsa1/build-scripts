from setuptools import setup
from setuptools.dist import Distribution


class BinaryDistribution(Distribution):
    """Mark the wheel as platform-specific: it ships compiled libraries."""

    def has_ext_modules(self):
        return True


setup(
    name="ompi",
    version="@VERSION@",
    packages=["ompi"],
    package_data={"ompi": ["**/*"]},
    include_package_data=True,
    distclass=BinaryDistribution,
)
