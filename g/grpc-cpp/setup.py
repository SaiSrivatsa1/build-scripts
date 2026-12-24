import os

from setuptools import setup
from setuptools.dist import Distribution
from wheel.bdist_wheel import bdist_wheel


class SDKDistribution(Distribution):
    def has_ext_modules(self):
        # Keep the native SDK in platlib, alongside its distribution metadata.
        return True


class SDKWheel(bdist_wheel):
    def get_tag(self):
        _, _, platform = super().get_tag()
        return "py3", "none", platform


setup(
    version=os.environ["GRPC_CPP_VERSION"],
    distclass=SDKDistribution,
    cmdclass={"bdist_wheel": SDKWheel},
)
