from setuptools import Distribution, setup
from wheel.bdist_wheel import bdist_wheel as _bdist_wheel


class BinaryDistribution(Distribution):
    # Makes the install step use platlib, which auditwheel requires for ELF files.
    def has_ext_modules(self):
        return True


class bdist_wheel(_bdist_wheel):
    # The wheel carries native libraries but no Python extension, so it is
    # platform-specific yet interpreter-independent (py2.py3-none-<platform>).
    def get_tag(self):
        _, _, plat = super().get_tag()
        return "py2.py3", "none", plat


setup(
    name="pcre",
    version="@VERSION@",
    description="PCRE (Perl Compatible Regular Expressions) native libraries",
    url="https://github.com/luvit/pcre",
    license="BSD-3-Clause",
    license_files=["pcre/LICENSE"],
    packages=["pcre"],
    package_data={"pcre": ["**/*"]},
    include_package_data=True,
    distclass=BinaryDistribution,
    cmdclass={"bdist_wheel": bdist_wheel},
)
