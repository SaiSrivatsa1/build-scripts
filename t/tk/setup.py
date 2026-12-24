from setuptools import setup

setup(
    name="tk",
    version="@VERSION@",
    description="Tk GUI toolkit built for s390x",
    packages=["tk"],
    package_data={"tk": ["**/*"]},
    include_package_data=True,
    license_files=["LICENSE"],
    zip_safe=False,
)
