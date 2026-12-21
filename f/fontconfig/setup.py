"""Package native fontconfig files with a version-only Python module."""
import os
from pathlib import Path

from setuptools import Distribution, setup
from wheel.bdist_wheel import bdist_wheel


class NativeDistribution(Distribution):
    def has_ext_modules(self):
        return True


class NativePayloadWheel(bdist_wheel):
    def finalize_options(self):
        super().finalize_options()
        self.root_is_pure = False

    def get_tag(self):
        return "py3", "none", super().get_tag()[2]


payload = Path("python_package/fontconfig")
if not payload.is_dir():
    raise RuntimeError("Stage the native fontconfig installation before building")

setup(
    version=os.environ["FONTCONFIG_PYTHON_VERSION"],
    packages=["fontconfig"],
    package_dir={"": "python_package"},
    package_data={"fontconfig": [p.relative_to(payload).as_posix()
                                 for p in sorted(payload.rglob("*")) if p.is_file()]},
    include_package_data=False,
    license_files=["LICENSE", "COPYING"],
    distclass=NativeDistribution,
    cmdclass={"bdist_wheel": NativePayloadWheel},
    zip_safe=False,
)
