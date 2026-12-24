#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : opencv-python-headless
# Version       : 92 (wheel version 4.13.0.92, bundles OpenCV 4.13.0)
# Source repo   : https://github.com/opencv/opencv-python
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - PyPI package, but PyPI has no s390x wheel, so it is built from source
#     (NOARCH=false). Only the non-contrib headless flavour is built.
#   - Upstream git tags are just the build number ("92"), not "4.13.0.92".
#     find_version.py runs "git describe --tags", so cloning tag 92 yields the
#     wheel version 4.13.0.92.
#   - The opencv/ git submodule (OpenCV 4.13.0) is fetched in post_clone().
#     opencv_contrib / opencv_extra / multibuild are not needed.
#   - pyproject.toml pins "setuptools==59.2.0" for Python < 3.12. The template
#     builds with "python -m build --no-isolation" in a venv that has
#     setuptools<70, so the pin is relaxed to "setuptools<70" in post_clone().
#   - ENABLE_HEADLESS=1 selects opencv-python-headless (no GTK/Qt).
#   - The build backend needs numpy>=2, scikit-build and packaging in the
#     active venv (--no-isolation). numpy has no s390x wheel on PyPI, so it is
#     compiled once into /output/deps and reused by the build and test venvs
#     through PIP_FIND_LINKS.
#   - No ffmpeg-devel in UBI 9; FFmpeg 5.1.x (the series used by upstream's
#     own Dockerfile) is built from source in pre_build() with only LGPL
#     components (no GPL / nonfree / external codecs) and the tarball is
#     sha256-verified. The shared libs are bundled into the wheel by
#     auditwheel (LD_LIBRARY_PATH is exported for that).
#   - OpenCV 4.13.0 read_chunk() already uses png_get_uint_32() (big-endian
#     safe) and the chunk-id constants are correct big-endian values, so the
#     grfmt_png.cpp patch is skipped. The patch is still applied conditionally
#     for older submodule pins that carry the *(uint32_t*) cast.
#   - The source tree contains a cv2/ directory that would shadow the
#     installed wheel, so tests run from tests/ with --import-mode=importlib
#     and the smoke test asserts cv2 is imported from site-packages.
#   - JPEG/PNG/etc. are not asserted in build info because the bundled vs
#     system libraries differ on s390x; behaviour is tested by round trips.
#   - Wheel size: the package index rejects files over 25 MiB, and the default
#     build is ~34 MB. It is reduced by (1) building FFmpeg with only the
#     common codecs/containers instead of everything, (2) building OpenCV
#     without LAPACK, which avoids bundling libopenblas + libgfortran (~6 MB;
#     setup.py hardcodes -DWITH_LAPACK=ON, so it is patched in post_clone())
#     and (3) linking cv2 stripped. Not included as a result: HEVC/VP9/AV1
#     decoding, and OpenCV's LAPACK-accelerated linear algebra (OpenCV's
#     built-in fallbacks are used instead).
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="opencv-python-headless"
PACKAGE_VERSION="${1:-92}"
# Upstream opencv-python uses build number tags (e.g. 92, not 4.13.0.92).
# If a 4-part semantic version like 4.13.0.92 is passed, extract the build number tag.
if [[ "${PACKAGE_VERSION}" =~ ^[0-9]+\.[0-9]+\.[0-9]+\.([0-9]+)$ ]]; then
    PACKAGE_VERSION="${BASH_REMATCH[1]}"
fi

PACKAGE_URL="https://github.com/opencv/opencv-python"
CLONE_DIR="opencv-python"

NOARCH="false"

RH_DEP_PKGS="git cmake make gcc gcc-c++ python3-devel python3-pip pkg-config wget tar xz libjpeg-turbo-devel libpng-devel zlib-devel"
DEB_DEP_PKGS="git cmake make gcc g++ python3-dev python3-pip python3-venv pkg-config wget tar xz-utils libjpeg-dev libpng-dev zlib1g-dev"
SLES_DEP_PKGS="git cmake make gcc gcc-c++ python3-devel python3-pip pkg-config wget tar xz libjpeg8-devel libpng16-devel zlib-devel"

SOURCE_DIR="/workspace/opencv-python"

# FFmpeg 5.1 is the maintained series matching upstream's wheels.
FFMPEG_VERSION="5.1.10"
FFMPEG_SHA256="392306d6fc45dab0e9e0ea55381e071842e83a2fb31d320aeda40477a7766293"
FFMPEG_PREFIX="/tmp/opencv-ffmpeg-slim"

post_clone() {
    cd "${SOURCE_DIR}"

    log_info "Fetching the opencv submodule..."
    git submodule update --init --recursive --depth 1 opencv \
        || git submodule update --init --recursive opencv

    # Relax the setuptools pin so --no-isolation builds accept the venv's
    # setuptools<70 (only the version spec changes, markers are kept).
    if [ -f pyproject.toml ]; then
        sed -i 's/setuptools==59\.2\.0/setuptools<70/' pyproject.toml
        grep -n "setuptools" pyproject.toml || true

        # Tag 92 pins exact numpy versions per Python (2.0.2 / 2.1.3 / 2.3.2).
        # --no-isolation checks them against the numpy that ensure_numpy()
        # compiled for s390x (newest 2.x that supports the interpreter, e.g.
        # 2.2.6 on 3.10), so relax the exact pins to ">=2.0.0". Extensions
        # built against numpy 2.x run on any numpy >= 2.0.
        sed -i -E 's/"numpy==[0-9.]+;/"numpy>=2.0.0;/' pyproject.toml
        grep -n "numpy" pyproject.toml || true
        if grep -q 'numpy==' pyproject.toml; then
            log_error "pyproject.toml still has an exact numpy pin"
            return 1
        fi
    fi

    # Big-endian fix for PNG decoding (see Notes).
    # Only needed when the submodule still carries the raw *(uint32_t*) cast
    # (OpenCV <= 4.11.x). OpenCV 4.12+ already uses png_get_uint_32(), so
    # the patch is skipped when the target line is absent.
    local png_src=opencv/modules/imgcodecs/src/grfmt_png.cpp
    if [ -f "${png_src}" ]; then
        if grep -q "return \*(uint32_t\*)(" "${png_src}"; then
            sed -i 's#return \*(uint32_t\*)(&chunk\.p\[4\]);#return (uint32_t)chunk.p[4] | ((uint32_t)chunk.p[5] << 8) | ((uint32_t)chunk.p[6] << 16) | ((uint32_t)chunk.p[7] << 24);#' "${png_src}"
            grep -q "(uint32_t)chunk.p\[7\] << 24" "${png_src}" \
                || { log_error "grfmt_png.cpp endianness patch did not apply"; return 1; }
        fi
    fi

    # Same effect as ENABLE_HEADLESS=1, in case the build is re-run from an
    # extracted sdist without the environment.
    echo 1 > headless.enabled

    # Build without LAPACK so libopenblas/libgfortran are not bundled (see
    # Notes). Fails the build if the upstream line ever changes.
    sed -i 's/-DWITH_LAPACK=ON/-DWITH_LAPACK=OFF/' setup.py
    grep -q '"-DWITH_LAPACK=OFF"' setup.py \
        || { log_error "setup.py LAPACK patch did not apply"; return 1; }
}

ensure_numpy() {
    # numpy has no s390x wheel: compile it once and share it between the
    # build and test venvs.
    mkdir -p /output/deps
    export PIP_FIND_LINKS=/output/deps
    if ! ls /output/deps/numpy-*.whl >/dev/null 2>&1; then
        log_info "Building numpy wheel (no s390x wheel on PyPI)..."
        pip wheel --no-deps -w /output/deps "numpy>=2.0.0"
    fi
    pip install "numpy>=2.0.0"
}

build_ffmpeg() {
    if [ -f "${FFMPEG_PREFIX}/lib/pkgconfig/libavformat.pc" ]; then
        return 0
    fi
    log_info "Building FFmpeg ${FFMPEG_VERSION} from source..."
    local src=/tmp/opencv-ffmpeg-src
    rm -rf "${src}"
    mkdir -p "${src}"
    # Retry the download: a truncated or error-page response fails the
    # checksum, and continuing would only fail later in ./configure.
    local attempt ok=""
    for attempt in 1 2 3 4 5; do
        rm -f "${src}/ffmpeg.tar.xz"
        wget -q --tries=3 --timeout=60 --retry-connrefused \
            "https://ffmpeg.org/releases/ffmpeg-${FFMPEG_VERSION}.tar.xz" \
            -O "${src}/ffmpeg.tar.xz" || true
        if echo "${FFMPEG_SHA256}  ${src}/ffmpeg.tar.xz" | sha256sum -c - >/dev/null 2>&1; then
            ok=1
            break
        fi
        log_warn "FFmpeg download attempt ${attempt} failed checksum ($(stat -c %s "${src}/ffmpeg.tar.xz" 2>/dev/null || echo 0) bytes); retrying..."
        sleep $((attempt * 10))
    done
    if [ -z "${ok}" ]; then
        log_error "FFmpeg ${FFMPEG_VERSION} tarball could not be downloaded with a valid sha256"
        return 1
    fi
    tar -xf "${src}/ffmpeg.tar.xz" -C "${src}" --strip-components=1
    (
        cd "${src}"
        # Only what OpenCV's VideoCapture/VideoWriter commonly needs; opencv
        # links libavcodec/libavformat/libavutil/libswscale only, so avdevice
        # and avfilter are not built.
        ./configure --prefix="${FFMPEG_PREFIX}" \
            --enable-shared --disable-static --enable-pic \
            --disable-doc --disable-programs --disable-debug \
            --disable-network --disable-autodetect \
            --disable-avdevice --disable-avfilter \
            --disable-everything \
            --enable-protocol=file,pipe \
            --enable-demuxer=mov,matroska,avi,mpegts,mpegps,flv,ogg,image2,mjpeg,h264,m4v,rawvideo \
            --enable-muxer=mp4,mov,matroska,avi,image2,mjpeg,rawvideo \
            --enable-parser=h264,mpeg4video,mpegvideo,mjpeg,aac,mpegaudio,vp8 \
            --enable-decoder=h264,mpeg4,mpeg2video,mjpeg,vp8,rawvideo,aac,mp3,pcm_s16le,pcm_s16be \
            --enable-encoder=mpeg4,mjpeg,rawvideo \
            --enable-bsf=aac_adtstoasc,h264_mp4toannexb,extract_extradata,mpeg4_unpack_bframes
        make -j"$(nproc)"
        make install
    )
}

pre_build() {
    # Build requirements of the scikit-build based backend (--no-isolation).
    pip install "scikit-build==0.19.1" packaging
    ensure_numpy

    build_ffmpeg
    export PKG_CONFIG_PATH="${FFMPEG_PREFIX}/lib/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"
    export LD_LIBRARY_PATH="${FFMPEG_PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"

    # Fail here (not after a multi-hour build) if OpenCV's FFmpeg detection,
    # which uses pkg-config for these four libs, cannot succeed.
    if ! pkg-config --exists libavcodec libavformat libavutil libswscale; then
        log_error "FFmpeg not resolvable via pkg-config (PKG_CONFIG_PATH=${PKG_CONFIG_PATH})"
        ls -la "${FFMPEG_PREFIX}/lib/pkgconfig" || true
        return 1
    fi
    log_info "FFmpeg for OpenCV: $(pkg-config --modversion libavformat) from ${FFMPEG_PREFIX}"

    # Link the cv2 module stripped (smaller wheel); exported after numpy and
    # FFmpeg are built so it only affects the OpenCV build.
    export LDFLAGS="-s${LDFLAGS:+ ${LDFLAGS}}"

    export ENABLE_HEADLESS=1
    export CMAKE_BUILD_PARALLEL_LEVEL="$(nproc)"

    cd "${SOURCE_DIR}"
}

pre_test() {
    ensure_numpy
    export LD_LIBRARY_PATH="${FFMPEG_PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"
}

custom_test_command() {
    log_info "Running opencv-python-headless tests..."
    # Run from tests/ (the sample video is opened relative to cwd). The source
    # tree has its own cv2/ package, which must not shadow the installed wheel.
    cp "${SCRIPT_DIR}/opencv_headless_smoke.py" "${SOURCE_DIR}/tests/"
    cd "${SOURCE_DIR}/tests"
    OPENCV_SAMPLE_VIDEO="${PWD}/SampleVideo_1280x720_1mb.mp4" \
        python -m pytest -v -p no:cacheprovider --import-mode=importlib \
        test.py opencv_headless_smoke.py
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
