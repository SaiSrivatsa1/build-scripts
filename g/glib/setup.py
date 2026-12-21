from setuptools import setup

setup(
    name="glib",
    version="@VERSION@",
    packages=["glib"],
    package_data={"glib": ["**/*"]},
    include_package_data=True,
    license_files=["glib/LICENSE"],
)
