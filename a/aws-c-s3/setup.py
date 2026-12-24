from setuptools import setup
from setuptools.dist import Distribution


class BinaryDistribution(Distribution):
    """The package ships compiled shared objects, so the wheel is platform-specific."""

    def has_ext_modules(self):
        return True


setup(
    name="aws-c-s3",
    version="@VERSION@",
    description="AWS-C-S3: asynchronous AWS S3 client library (native build)",
    url="https://github.com/awslabs/aws-c-s3",
    license="Apache-2.0",
    packages=["aws_c_s3"],
    package_data={"aws_c_s3": ["**/*"]},
    include_package_data=True,
    distclass=BinaryDistribution,
    zip_safe=False,
)
