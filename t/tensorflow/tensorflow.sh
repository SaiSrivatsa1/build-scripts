#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tensorflow
# Version       : v2.18.1
# Source repo   : https://github.com/tensorflow/tensorflow
# Tested on     : UBI:9.8
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Sai-Sindhuri-Avulamanda <Sai.Sindhuri.Avulamanda@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - Bazel-built TensorFlow wheel; Bazel 6.5.0 is bootstrapped from its dist zip
#   - s390x needs big-endian ICU conversion data and a locally built tensorflow_io_gcs_filesystem
#   - Only java-21-openjdk-devel is requested (Bazel bootstrap); hdf5 comes from BUILD_DEPS for h5py
#   - custom_install() runs ./configure and bazel, then publishes the wheel and the unpacked artifact
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="tensorflow"
PACKAGE_VERSION="${1:-v2.18.1}"
PACKAGE_URL="https://github.com/tensorflow/tensorflow"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="tensorflow"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
BUILD_DEPS="hdf5"
LICENSE_SPDX="Apache-2.0"
SKIP_TESTS="true"

# REQUIRED: Dependencies
RH_DEP_PKGS="java-21-openjdk-devel"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# OPTIONAL: Build configuration
BAZEL_VERSION="6.5.0"
# Bazel defaults to one job per CPU. Sizing this from /proc/meminfo picked 5 jobs, because inside a
# container that file reports the HOST's memory and not the cgroup limit the kernel enforces, and the
# build was OOM-killed mid-compile ("Server terminated abruptly ... 'Socket closed'")
BAZEL_JOBS=2

# CALLBACK: pre_packages: before the distro packages are installed
pre_packages() {
    sudo ln -sf /usr/bin/gcc /usr/bin/s390x-linux-gnu-gcc
    sudo ln -sf /usr/bin/g++ /usr/bin/s390x-linux-gnu-g++
}

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
    # h5py has no s390x wheel, so Bazel's hermetic pypi_h5py builds it from sdist and exceeds
    # rules_python's default 600s whl_library timeout ("Timed out"); raise it for pip_parse
    sed -i 's|^\(\s*\)requirements_lock = REQUIREMENTS_WITH_LOCAL_WHEELS,|&\n\1timeout = 7200,|' \
        third_party/xla/third_party/py/python_init_pip.bzl
}

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    JAVA_HOME=$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")
    export JAVA_HOME
    export PATH="${JAVA_HOME}/bin:${HOME}/dist/bazel/output:${PATH}"
    sudo ln -sf "$(command -v patchelf)" /usr/bin/patchelf || return 1
    update_requirements_locks || return 1
    build_bazel || return 1
    build_icu_data || return 1
    build_io_gcs_wheel || return 1
    install_python_deps || return 1
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    yes "" | ./configure || return 1

    TF_SYSTEM_LIBS=boringssl bazel --output_base="${PWD}/.bazel" build --jobs="${BAZEL_JOBS}" --copt=-Wno-gnu-offsetof-extensions --cxxopt="-Wno-c23-extensions" --define tflite_with_xnnpack=false //tensorflow/tools/pip_package:wheel --repo_env=WHEEL_NAME=tensorflow --repo_env=GRPC_PYTHON_BUILD_SYSTEM_OPENSSL=1 --copt='-std=c2x' --copt='-D_POSIX_C_SOURCE=200112L'

    local build_status=$?
    [ "${build_status}" -eq 0 ] || return "${build_status}"

    # python.sh step 9 repairs, licenses and publishes whatever lands in dist/
    mkdir -p dist
    cp bazel-bin/tensorflow/tools/pip_package/wheel_house/tensorflow-*.whl dist/ || return 1

    # Ship the dependency the index cannot supply. tensorflow's own metadata
    # requires tensorflow-io-gcs-filesystem on python < 3.12, and PyPI has no
    # s390x build of it -- not even an sdist -- so installing the tensorflow
    # wheel on its own dies with "No matching distribution found for
    # tensorflow-io-gcs-filesystem". build_io_gcs_wheel() already builds it for
    # the build venv; publishing it beside the tensorflow wheel is what makes
    # the pair installable without this pipeline. It is the only requirement
    # install_python_deps() has to take with --no-index, which is how to tell
    # which ones need this treatment.
    cp "${HOME}"/io/dist/tensorflow_io_gcs_filesystem-*.whl dist/ || return 1

    # Publish the artifact: the unpacked wheel carries the headers and libtensorflow_framework
    mkdir -p "${prefix}"
    unzip -o -q dist/tensorflow-*.whl -d "${prefix}" || return 1
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"
}

# CALLBACK: pre_test: installs test prerequisites
pre_test() {
    install_python_deps || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    TF_SYSTEM_LIBS=boringssl bazel --output_base="${PWD}/.bazel" test --jobs="${BAZEL_JOBS}" --local_ram_resources=2048  --noshow_progress --copt=-Wno-gnu-offsetof-extensions --cxxopt="-Wno-c23-extensions" --define tflite_with_xnnpack=false --test_size_filters=small,medium --build_tests_only --keep_going --test_output=errors --verbose_failures=true --local_test_jobs=HOST_CPUS --copt='-std=c2x' --copt='-D_POSIX_C_SOURCE=200112L' --test_env=LD_LIBRARY_PATH --repo_env=GRPC_PYTHON_BUILD_SYSTEM_OPENSSL=1 --test_tag_filters=-no_oss,-oss_excluded,-oss_serial,-gpu,-tpu,-benchmark-test,-v1only --build_tag_filters=-no_oss,-oss_excluded,-oss_serial,-gpu,-tpu,-benchmark-test,-v1only --test_lang_filters=cc,py -- //tensorflow/... -//tensorflow/compiler/tf2tensorrt/... -//tensorflow/core/tpu/... -//tensorflow/lite/... -//tensorflow/tools/toolchains/...
    local test_status=$?
    [ "${test_status}" -eq 0 ] || return "${test_status}"
    printf -- "Tests completed. \n"
}

# CALLBACK: build_bazel
build_bazel() {
    [ -x "${HOME}/dist/bazel/output/bazel" ] && return 0
    (
        cd "${HOME}" || exit 1
        curl -fSL --retry 2 -o "bazel-${BAZEL_VERSION}-dist.zip" \
            "https://github.com/bazelbuild/bazel/releases/download/${BAZEL_VERSION}/bazel-${BAZEL_VERSION}-dist.zip" || exit 1
        mkdir -p dist/bazel && cd dist/bazel || exit 1
        unzip -o -q "../../bazel-${BAZEL_VERSION}-dist.zip" || exit 1
        chmod -R +w .
        # compile.sh unsets JAVA_TOOL_OPTIONS, so JDK_JAVA_OPTIONS is what carries --add-opens to its JVM on JDK 21
        env JDK_JAVA_OPTIONS="--add-opens=java.base/java.lang=ALL-UNNAMED" EXTRA_BAZEL_ARGS="--tool_java_runtime_version=local_jdk" bash ./compile.sh || exit 1
    ) || return 1
}

# CALLBACK: build_icu_data
#   See third_party/icu/data/BUILD.bazel: big-endian ICU data has to be generated on s390x
build_icu_data() {
    local icu_major="69"
    local icu_src="${HOME}/icu/icu4c/source"
    local tf_src="${PWD}"
    if ! ls "${icu_src}"/data/out/tmp/icu_conversion_data_big_endian.c.gz.* >/dev/null 2>&1; then
        if [ ! -d "${HOME}/icu" ]; then
            git clone --depth 1 --single-branch --branch "release-${icu_major}-1" \
                https://github.com/unicode-org/icu.git "${HOME}/icu" || return 1
        fi
        (
            cd "${icu_src}" || exit 1
            cat > filters.json <<'EOF'
{
  "localeFilter": {
    "filterType": "language",
    "includelist": [
      "en"
    ]
  }
}
EOF
            ICU_DATA_FILTER_FILE=filters.json ./runConfigureICU Linux || exit 1
            make clean && make || exit 1
            # Workaround makefile issue where not all of the resource files may have been processed
            find data/out/build/ -name '*pool.res' -print0 | xargs -0 touch
            make || exit 1
            cd data/out/tmp || exit 1
            LD_LIBRARY_PATH=../../../lib ../../../bin/genccode "icudt${icu_major}b.dat" || exit 1
            echo "U_CAPI const void * U_EXPORT2 uprv_getICUData_conversion() { return icudt${icu_major}b_dat.bytes; }" >> "icudt${icu_major}b_dat.c"
            cp "icudt${icu_major}b_dat.c" icu_conversion_data_big_endian.c
            gzip -f icu_conversion_data_big_endian.c
            split -a 3 -b 100000 icu_conversion_data_big_endian.c.gz icu_conversion_data_big_endian.c.gz.
        ) || return 1
    fi
    cp "${icu_src}"/data/out/tmp/icu_conversion_data_big_endian.c.gz.* "${tf_src}/third_party/icu/data/" || return 1
}

# CALLBACK: build_io_gcs_wheel
#   No s390x wheel for tensorflow_io_gcs_filesystem on PyPI; build it from tensorflow/io
build_io_gcs_wheel() {
    if [ ! -d "${HOME}/io" ]; then
        git clone -b v0.37.1 --depth 1 https://github.com/tensorflow/io.git "${HOME}/io" || return 1
    fi
    (
        cd "${HOME}/io" || exit 1
        rm -rf build dist
        python setup.py -q bdist_wheel --project tensorflow_io_gcs_filesystem || exit 1
    ) || return 1
}

# CALLBACK: install_python_deps
#   .venv-build and .venv-test are separate, so both hooks call this
install_python_deps() {
    # --no-cache-dir: the source-built numpy wheel stored under /workspace/.pip-cache vanished before pip installed it (FileNotFoundError)
    pip install --no-cache-dir numpy==2.0.2 ml-dtypes==0.4.1 h5py==3.13.0 grpcio==1.64.1 || return 1
    pip install --no-index --find-links "${HOME}/io/dist" tensorflow_io_gcs_filesystem==0.37.1 || return 1
}

# CALLBACK: update_requirements_locks
#   h5py 3.11.0 fails to build with Cython 3 / numpy 2 on Python 3.12; update Bazel's hermetic locks to 3.13.0 and ml-dtypes 0.4.1
update_requirements_locks() {
    python3 -c '
import re, glob

h5py_new = """h5py==3.13.0 \\
    --hash=sha256:10894c55d46df502d82a7a4ed38f9c3fdbcb93efb42e25d275193e093071fade \\
    --hash=sha256:1870e46518720023da85d0895a1960ff2ce398c5671eac3b1a41ec696b7105c3 \\
    --hash=sha256:21daf38171753899b5905f3d82c99b0b1ec2cbbe282a037cad431feb620e62ec \\
    --hash=sha256:22ffe2a25770a2d67213a1b94f58006c14dce06933a42d2aaa0318c5868d1508 \\
    --hash=sha256:337af114616f3656da0c83b68fcf53ecd9ce9989a700b0883a6e7c483c3235d4 \\
    --hash=sha256:357e6dc20b101a805ccfd0024731fbaf6e8718c18c09baf3b5e4e9d198d13fca \\
    --hash=sha256:477c58307b6b9a2509c59c57811afb9f598aedede24a67da808262dfa0ee37b4 \\
    --hash=sha256:4f97ecde7ac6513b21cd95efdfc38dc6d19f96f6ca6f2a30550e94e551458e0a \\
    --hash=sha256:5540daee2b236d9569c950b417f13fd112d51d78b4c43012de05774908dff3f5 \\
    --hash=sha256:560e71220dc92dfa254b10a4dcb12d56b574d2d87e095db20466b32a93fec3f9 \\
    --hash=sha256:56dd172d862e850823c4af02dc4ddbc308f042b85472ffdaca67f1598dff4a57 \\
    --hash=sha256:57c4c74f627c616f02b7aec608a8c706fe08cb5b0ba7c08555a4eb1dde20805a \\
    --hash=sha256:782ff0ac39f455f21fd1c8ebc007328f65f43d56718a89327eec76677ebf238a \\
    --hash=sha256:82690e89c72b85addf4fc4d5058fb1e387b6c14eb063b0b879bf3f42c3b93c35 \\
    --hash=sha256:851ae3a8563d87a5a0dc49c2e2529c75b8842582ccaefbf84297d2cfceeacd61 \\
    --hash=sha256:8a8e38ef4ceb969f832cc230c0cf808c613cc47e31e768fd7b1106c55afa1cb8 \\
    --hash=sha256:9c82ece71ed1c2b807b6628e3933bc6eae57ea21dac207dca3470e3ceaaf437c \\
    --hash=sha256:be949b46b7388074c5acae017fbbe3e5ba303fd9daaa52157fdfef30bbdacadd \\
    --hash=sha256:c10f061764d8dce0a9592ce08bfd5f243a00703325c388f1086037e5d619c5f1 \\
    --hash=sha256:d2cf6a231a07c14acd504a945a6e9ec115e0007f675bde5e0de30a4dc8d86a31 \\
    --hash=sha256:d571644958c5e19a61c793d8d23cd02479572da828e333498c9acc463f4a3997 \\
    --hash=sha256:d6f13f9b5ce549448c01e4dfe08ea8d1772e6078799af2c1c8d09e941230a90d \\
    --hash=sha256:e520ec76de00943dd017c8ea3f354fa1d2f542eac994811943a8faedf2a7d5cb \\
    --hash=sha256:e79d8368cd9295045956bfb436656bea3f915beaa11d342e9f79f129f5178763 \\
    --hash=sha256:f35640e81b03c02a88b8bf99fb6a9d3023cc52f7c627694db2f379e0028f2868 \\
    --hash=sha256:fb267ce4b83f9c42560e9ff4d30f60f7ae492eacf9c7ede849edf8c1b860e16b"""

ml_dtypes_new = """ml-dtypes==0.4.1 \\
    --hash=sha256:126e7d679b8676d1a958f2651949fbfa182832c3cd08020d8facd94e4114f3e9 \\
    --hash=sha256:15fdd922fea57e493844e5abb930b9c0bd0af217d9edd3724479fc3d7ce70e3f \\
    --hash=sha256:1fe8b5b5e70cd67211db94b05cfd58dace592f24489b038dc6f9fe347d2e07d5 \\
    --hash=sha256:274cc7193dd73b35fb26bef6c5d40ae3eb258359ee71cd82f6e96a8c948bdaa6 \\
    --hash=sha256:2d55b588116a7085d6e074cf0cdb1d6fa3875c059dddc4d2c94a4cc81c23e975 \\
    --hash=sha256:560be16dc1e3bdf7c087eb727e2cf9c0e6a3d87e9f415079d2491cc419b3ebf5 \\
    --hash=sha256:74c6cfb5cf78535b103fde9ea3ded8e9f16f75bc07789054edc7776abfb3d752 \\
    --hash=sha256:772426b08a6172a891274d581ce58ea2789cc8abc1c002a27223f314aaf894e7 \\
    --hash=sha256:827d3ca2097085cf0355f8fdf092b888890bb1b1455f52801a2d7756f056f54b \\
    --hash=sha256:8c09a6d11d8475c2a9fd2bc0695628aec105f97cab3b3a3fb7c9660348ff7d24 \\
    --hash=sha256:9f5e8f75fa371020dd30f9196e7d73babae2abd51cf59bdd56cb4f8de7e13354 \\
    --hash=sha256:ad0b757d445a20df39035c4cdeed457ec8b60d236020d2560dbc25887533cf50 \\
    --hash=sha256:df0fb650d5c582a9e72bb5bd96cfebb2cdb889d89daff621c8fbc60295eba66c \\
    --hash=sha256:e138a9b7a48079c900ea969341a5754019a1ad17ae27ee330f7ebf43f23877f9 \\
    --hash=sha256:e35e486e97aee577d0890bc3bd9e9f9eece50c08c163304008587ec8cfe7575b \\
    --hash=sha256:ef0d7e3fece227b49b544fa69e50e607ac20948f0043e9f76b44f35f229ea450 \\
    --hash=sha256:fad5f2de464fd09127e49b7fd1252b9006fb43d2edc1ff112d390c324af5ca7a"""

for f in glob.glob("requirements_lock_*.txt"):
    with open(f, "r") as fp:
        c = fp.read()
    c = re.sub(r"h5py==3\.11\.0\s*\\\n(\s*--hash=[^\n]+\n)*", h5py_new + "\n", c)
    c = re.sub(r"ml-dtypes==0\.4\.0\s*\\\n(\s*--hash=[^\n]+\n)*", ml_dtypes_new + "\n", c)
    with open(f, "w") as fp:
        fp.write(c)
'
}

# Bazel bootstrap and the Bazel server need this JDK
# JAVA_HOME is resolved inside pre_build() after java-21-openjdk-devel is installed
export JAVA_TOOL_OPTIONS="--add-opens=java.base/java.lang=ALL-UNNAMED"
export GRPC_PYTHON_BUILD_SYSTEM_OPENSSL=True
export GRPC_PYTHON_BUILD_SYSTEM_ZLIB=True
# Without it Bazel picks its default hermetic Python (3.12) whatever interpreter the matrix runs
export HERMETIC_PYTHON_VERSION="${PYTHON_VERSION}"
# clang-21 miscompiles numpy's s390x VX SIMD intrinsics (-mzvector) when Bazel uses it as CC
# for the hermetic pip wheel installer; configure.py writes repo_env=CC=<clang> only when TF_NEED_CLANG=1
export TF_NEED_CLANG=0
export TF_NEED_OPENCL_SYCL=0
export TF_NEED_CUDA=0
export TF_NEED_MKL=0

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
