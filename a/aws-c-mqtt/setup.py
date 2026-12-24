from setuptools import setup
from setuptools.dist import Distribution


class BinaryDistribution(Distribution):
    """Mark the wheel as platform-specific: it ships compiled shared objects."""

    def has_ext_modules(self):
        return True


setup(
    name="aws_c_mqtt",
    version="@VERSION@",
    description="C99 implementation of the MQTT 3.1.1 and MQTT 5 specifications",
    url="https://github.com/awslabs/aws-c-mqtt",
    license="Apache-2.0",
    license_files=["aws_c_mqtt/LICENSE"],
    packages=["aws_c_mqtt"],
    package_data={"aws_c_mqtt": ["**/*"]},
    include_package_data=True,
    distclass=BinaryDistribution,
)
