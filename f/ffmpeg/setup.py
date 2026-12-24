from setuptools import setup
from setuptools.command.bdist_wheel import bdist_wheel
from setuptools.dist import Distribution


class BinaryDistribution(Distribution):
    """The package ships compiled binaries, so the wheel must be platform-specific."""

    def has_ext_modules(self):
        return True


class PlatformWheel(bdist_wheel):
    """FFmpeg binaries depend on the platform, but not on the Python ABI."""

    def get_tag(self):
        _, _, platform = super().get_tag()
        return "py3", "none", platform


setup(
    name="ffmpeg",
    version="@VERSION@",
    description="FFmpeg multimedia framework built from source for s390x",
    url="https://github.com/FFmpeg/FFmpeg",
    license="GPL-3.0-or-later",
    packages=["ffmpeg"],
    package_data={"ffmpeg": ["**/*"]},
    include_package_data=True,
    distclass=BinaryDistribution,
    cmdclass={"bdist_wheel": PlatformWheel},
    zip_safe=False,
)
