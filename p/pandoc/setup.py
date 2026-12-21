from setuptools import setup

setup(
    name="pandoc",
    version="@VERSION@",
    description="Pandoc binary wheel for s390x",
    packages=["pandoc"],
    package_data={"pandoc": ["**/*"]},
    include_package_data=True,
    license_files=["LICENSE"],
    entry_points={"console_scripts": ["pandoc=pandoc:main"]},
    python_requires=">=3.10",
)
