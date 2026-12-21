from setuptools import setup, find_packages

setup(
    name="pixman",
    version="@VERSION@",
    description="Pixman pixel manipulation library (native wheel)",
    packages=find_packages(),
    package_data={
        "pixman": [
            "lib/*",
            "lib/**/*",
            "include/*",
            "include/**/*",
            "LICENSE",
        ],
    },
    include_package_data=True,
    license="MIT",
    zip_safe=False,
)
