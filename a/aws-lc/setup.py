from setuptools import setup
from setuptools.dist import Distribution


class BinaryDistribution(Distribution):
    """The wheel ships compiled shared objects, so it must get a platform tag."""

    def has_ext_modules(self):
        return True


setup(
    name="aws-lc",
    version="@VERSION@",
    description="AWS-LC general-purpose cryptographic library (headers and shared libraries)",
    license="Apache-2.0",
    python_requires=">=3.10",
    packages=["aws_lc"],
    package_data={"aws_lc": ["**/*"]},
    include_package_data=True,
    distclass=BinaryDistribution,
)
