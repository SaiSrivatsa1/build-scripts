from setuptools import setup


setup(
    name="brunsli",
    version="@VERSION@",
    description="Brunsli lossless JPEG repacking library",
    url="https://github.com/google/brunsli",
    license_files=["LICENSE"],
    packages=["brunsli"],
    package_data={"brunsli": ["**/*"]},
    include_package_data=True,
)
