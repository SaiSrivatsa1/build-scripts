#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : ffmpeg
# Version       : n7.1
# Source repo   : https://github.com/FFmpeg/FFmpeg.git
# Tested on     : UBI:9.6
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to n7.1, overridable as $1
# =============================================================================
PACKAGE_NAME="ffmpeg"
PACKAGE_VERSION="${1:-n7.1}"
PACKAGE_URL="https://github.com/FFmpeg/FFmpeg.git"

# =============================================================================
# Artifact Declaration (Tier 0 - no artifact dependencies)
# =============================================================================
PROVIDES_ARTIFACT="ffmpeg"
ARTIFACT_VERSION="${PACKAGE_VERSION#n}"
ARTIFACT_VERSION="${ARTIFACT_VERSION//_/.}"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
# Upstream ships LICENSE.md and COPYING.* only; _copy_license searches ${PWD} for this name
LICENSE_FILE="LICENSE.md"
LICENSE_SPDX="GPL-3.0-or-later"

# setup.py imports setuptools.command.bdist_wheel, which exists only in setuptools>=70.1
SETUPTOOLS_VERSION=">=70.1"

# Codec libraries live in ${HOME}, which survives between attempts
DEPS_PREFIX="${HOME}/custom-libs"
DEPS_SRC="${DEPS_PREFIX}/src"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building ffmpeg
# =============================================================================
RH_DEP_PKGS="automake libtool rsync"
DEB_DEP_PKGS="automake libtool rsync"
SLES_DEP_PKGS="automake libtool rsync"

# =============================================================================
# pre_build: Install meson/ninja and build codec libraries from source
# =============================================================================
pre_build() {
    pip install meson ninja || return 1
    build_lame_from_source || return 1
    build_opus_from_source || return 1
    build_dav1d_from_source || return 1
    build_fdk_aac_from_source || return 1
    build_x264_from_source || return 1
}

# =============================================================================
# custom_install: Build FFmpeg and wrap as Python wheel
# =============================================================================
custom_install() {
    local prefix staging
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    staging="${PWD}/wheel_staging"

    mkdir -p "${prefix}" || return 1
    # --optflags replaces FFmpeg's default -O3; h264 conformance output is wrong on s390x at -O3
    # --arch=s390x ensures correct big-endian put_bits code path on s390x
    # ff_h264_cabac_tables is align(1) and can land on an odd address, which s390x relocations cannot
    # address; fate-cabac then spins forever in put_bits (see "put_bits buffer too small" flood).
    sed -i 's/DECLARE_ASM_ALIGNED(1, const uint8_t, ff_h264_cabac_tables)/DECLARE_ASM_ALIGNED(2, const uint8_t, ff_h264_cabac_tables)/' libavcodec/cabac.c || return 1
    grep -q 'DECLARE_ASM_ALIGNED(2, const uint8_t, ff_h264_cabac_tables)' libavcodec/cabac.c || return 1
    ./configure --prefix="${prefix}" \
        --extra-cflags="${CFLAGS}" --extra-ldflags="${LDFLAGS}" \
        --arch=s390x \
        --optflags=-O2 \
        --enable-gpl --enable-nonfree --enable-version3 \
        --enable-libx264 --enable-libfdk-aac --enable-libmp3lame \
        --enable-libopus --enable-libdav1d || return 1
    make -j"$(nproc)" || return 1
    make install || return 1

    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    rm -rf "${staging}"
    mkdir -p "${staging}/ffmpeg" || return 1
    cp -r "${prefix}/." "${staging}/ffmpeg/" || return 1
    rm -f "${staging}/ffmpeg/env.sh" "${staging}/ffmpeg/manifest.json"
    touch "${staging}/ffmpeg/__init__.py"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py" || return 1
    cp "${SCRIPT_DIR}/pyproject.toml" "${SCRIPT_DIR}/MANIFEST.in" "${staging}/" || return 1
    _copy_license "${staging}"

    mkdir -p "${PWD}/dist"
    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}" || return 1
    ls "${PWD}"/dist/*.whl > /dev/null || return 1
}

# =============================================================================
# custom_test_command: Run upstream FFmpeg FATE test suite
# =============================================================================
custom_test_command() {
    local samples="${HOME}/fate-suite"
    # fate-ffmpeg-spec-disposition reads $(TARGET_SAMPLES)/mpegts/pmtchange.ts; without SAMPLES it
    # opens "/mpegts/pmtchange.ts". The reference run fetched the suite with `make fate-rsync`.
    make fate-rsync SAMPLES="${samples}" || return 1
    # ld from gcc-toolset-13 segfaults linking test binaries; -B/usr/bin uses the system ld.
    make CC="gcc -B/usr/bin" LD="gcc -B/usr/bin" SAMPLES="${samples}" fate -j"$(nproc)" || {
        st=$?
        # Surface stderr captured by FATE so the next log shows the exact failure reason
        cat tests/data/fate/ffmpeg-spec-disposition.err 2>/dev/null
        return "${st}"
    }
}

# =============================================================================
# Codec library helpers (built from source into ${DEPS_PREFIX})
# =============================================================================

# build_dav1d_from_source: Build dav1d (AV1 decoder) with meson/ninja
build_dav1d_from_source() {
    [[ -f "${DEPS_PREFIX}/dav1d/lib/pkgconfig/dav1d.pc" ]] && return 0
    (
        mkdir -p "${DEPS_SRC}" && cd "${DEPS_SRC}" || exit 1
        rm -rf dav1d
        git clone --depth 1 --branch 1.4.3 https://code.videolan.org/videolan/dav1d.git || exit 1
        cd dav1d || exit 1
        meson setup build --prefix="${DEPS_PREFIX}/dav1d" --libdir=lib || exit 1
        ninja -C build || exit 1
        ninja -C build install || exit 1
    )
}

# build_fdk_aac_from_source: Build fdk-aac (AAC encoder) with autotools
build_fdk_aac_from_source() {
    [[ -f "${DEPS_PREFIX}/fdk-aac/lib/pkgconfig/fdk-aac.pc" ]] && return 0
    (
        mkdir -p "${DEPS_SRC}" && cd "${DEPS_SRC}" || exit 1
        rm -rf fdk-aac
        git clone --depth 1 --branch v2.0.3 https://github.com/mstorsjo/fdk-aac.git || exit 1
        cd fdk-aac || exit 1
        autoreconf -fiv || exit 1
        ./configure --prefix="${DEPS_PREFIX}/fdk-aac" --disable-shared || exit 1
        make -j"$(nproc)" || exit 1
        make install || exit 1
    )
}

# build_lame_from_source: Build libmp3lame (MP3 encoder) with autotools
build_lame_from_source() {
    [[ -f "${DEPS_PREFIX}/lame/lib/libmp3lame.so" ]] && return 0
    (
        mkdir -p "${DEPS_SRC}" && cd "${DEPS_SRC}" || exit 1
        rm -rf lame-3.100
        curl --http1.1 -fSL --retry 2 --retry-all-errors -o lame-3.100.tar.gz \
            https://downloads.sourceforge.net/project/lame/lame/3.100/lame-3.100.tar.gz || exit 1
        tar -xzf lame-3.100.tar.gz && cd lame-3.100 || exit 1
        ./configure --enable-shared --prefix="${DEPS_PREFIX}/lame" || exit 1
        make -j"$(nproc)" || exit 1
        make install || exit 1
    )
}

# build_opus_from_source: Build libopus (Opus codec) with autotools
build_opus_from_source() {
    [[ -f "${DEPS_PREFIX}/opus/lib/libopus.so" ]] && return 0
    (
        mkdir -p "${DEPS_SRC}" && cd "${DEPS_SRC}" || exit 1
        rm -rf opus-1.4
        curl --http1.1 -fSL --retry 2 --retry-all-errors -o opus-1.4.tar.gz \
            https://downloads.xiph.org/releases/opus/opus-1.4.tar.gz || exit 1
        tar -xzf opus-1.4.tar.gz && cd opus-1.4 || exit 1
        ./configure --prefix="${DEPS_PREFIX}/opus" --enable-shared || exit 1
        make -j"$(nproc)" || exit 1
        make install || exit 1
    )
}

# build_x264_from_source: Build x264 (H.264 encoder) with autotools
build_x264_from_source() {
    [[ -f "${DEPS_PREFIX}/x264/lib/pkgconfig/x264.pc" ]] && return 0
    (
        mkdir -p "${DEPS_SRC}" && cd "${DEPS_SRC}" || exit 1
        rm -rf x264
        # x264 has no release tags; its "stable" branch is the supported line
        git clone --depth 1 --branch stable https://code.videolan.org/videolan/x264.git || exit 1
        cd x264 || exit 1
        ./configure --prefix="${DEPS_PREFIX}/x264" --enable-shared || exit 1
        make -j"$(nproc)" || exit 1
        make install || exit 1
    )
}

# =============================================================================
# Make the codec libraries visible to ./configure, make and the test phase
# =============================================================================
for _dep in x264 opus lame dav1d fdk-aac; do
    export PKG_CONFIG_PATH="${DEPS_PREFIX}/${_dep}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
    export CFLAGS="-I${DEPS_PREFIX}/${_dep}/include ${CFLAGS:-}"
    export LDFLAGS="-L${DEPS_PREFIX}/${_dep}/lib ${LDFLAGS:-}"
    export LD_LIBRARY_PATH="${DEPS_PREFIX}/${_dep}/lib:${LD_LIBRARY_PATH:-}"
done
unset _dep

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
