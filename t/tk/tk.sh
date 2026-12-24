#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tk
# Version       : 8.6.14-src
# Source repo   : https://downloads.sourceforge.net/project/tcl/Tcl/8.6.14/tk8.6.14-src.tar.gz
# Tested on     : UBI:9.8
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : sai.sindhuri.avulamanda@ibm.com
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
#     from source because UBI has no -devel package for them, and Xvfb needs them to run the tests
#
# Notes:
#   - Tk GUI toolkit built from the release tarball with autoconf (unix/configure)
#   - Installed prefix is published as an artifact and wrapped whole into one wheel
#   - Tests are upstream's `make test` suite in unix/
#   - pixman comes from the pixman artifact; libfontenc, libXfont2, libxkbfile and xkbcomp are built
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="tk"
PACKAGE_VERSION="${1:-8.6.14-src}"
PACKAGE_URL="https://downloads.sourceforge.net/project/tcl/Tcl/8.6.14/tk8.6.14-src.tar.gz"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="tk"
ARTIFACT_VERSION="${PACKAGE_VERSION%-src}"
BUILD_DEPS="pixman:0.40.0"
CLONE_DIR="/workspace/${PACKAGE_NAME}"
LICENSE_SPDX="TCL"

# REQUIRED: Dependencies
RH_DEP_PKGS="libX11-devel tcl-devel xkeyboard-config"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# OPTIONAL: Build configuration
# Xvfb lives outside the checkout so it survives the per-run clean; guarded on the installed binary
XVFB_PREFIX="${HOME}/xvfb-1.20.14"

# CALLBACK: pre_clone: before the source is cloned
pre_clone() {
    local _archive="${CLONE_DIR}.archive"
    if [[ -s "${_archive}" ]] && ! tar -tf "${_archive}" >/dev/null 2>&1; then
        rm -f "${_archive}"
    fi
    if [[ ! -s "${_archive}" ]]; then
        curl --http1.1 -fSL --retry 2 --retry-all-errors -o "${_archive}" "${PACKAGE_URL}" || return 1
    fi
    rm -rf "${CLONE_DIR}"
    mkdir -p "${CLONE_DIR}"
    tar -xf "${_archive}" --strip-components=1 -C "${CLONE_DIR}" || return 1
    git -C "${CLONE_DIR}" init -q
    git -C "${CLONE_DIR}" add -A
    git -C "${CLONE_DIR}" -c user.email=build@localhost -c user.name=build \
        commit -q -m "${PACKAGE_NAME} ${PACKAGE_VERSION}"
    git -C "${CLONE_DIR}" tag "${PACKAGE_VERSION}"
}

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    build_xvfb_from_source || return 1
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix dest staging
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    dest="${PWD}/_install_root"
    staging="${PWD}/_wheel_staging"

    (cd unix && ./configure --prefix="${prefix}" && make -j4) || return 1

    rm -rf "${dest}"
    make -C unix install DESTDIR="${dest}" || return 1
    [ -d "${dest}${prefix}" ] || return 1
    mkdir -p "${prefix}"
    cp -a --remove-destination "${dest}${prefix}/." "${prefix}/" || return 1

    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}" \
        "${PACKAGE_URL}" "${LICENSE_SPDX}"

    rm -rf "${staging}"
    mkdir -p "${staging}/tk" || return 1
    cp -r "${dest}${prefix}/." "${staging}/tk/" || return 1
    rm -f "${staging}/tk/env.sh" "${staging}/tk/manifest.json"
    touch "${staging}/tk/__init__.py"
    _copy_license "${staging}"
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"

    python -m build --wheel --no-isolation --outdir "${PWD}/dist" "${staging}" || return 1
    ls "${PWD}"/dist/*.whl > /dev/null || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    "${XVFB_PREFIX}/bin/Xvfb" :99 -screen 0 1024x768x16 &
    local xvfb_pid=$!
    sleep 1
    local status=0
    DISPLAY=:99 make -C unix test || status=$?
    kill "${xvfb_pid}" 2>/dev/null
    wait "${xvfb_pid}" 2>/dev/null
    return "${status}"
}

# CALLBACK: build_xvfb_from_source
build_xvfb_from_source() {
    [ -x "${XVFB_PREFIX}/bin/Xvfb" ] && return 0
    local src dep
    src="$(mktemp -d)" || return 1
    # Order matters: libXfont2 needs libfontenc, xkbcomp needs libxkbfile.
    # libXfont2 is built --disable-freetype: Xvfb only needs the built-in font backends.
    for dep in xtrans-1.4.0:lib libfontenc-1.1.4:lib libXfont2-2.0.6:lib libxkbfile-1.1.0:lib xkbcomp-1.4.5:app; do
        mkdir -p "${src}/${dep%%:*}"
        curl --http1.1 -fSL --retry 2 --retry-all-errors \
            -o "${src}/${dep%%:*}.tar.gz" \
            "https://www.x.org/releases/individual/${dep##*:}/${dep%%:*}.tar.gz" || return 1
        tar -xf "${src}/${dep%%:*}.tar.gz" --strip-components=1 -C "${src}/${dep%%:*}" || return 1
        local opts=""
        [[ "${dep}" == libXfont2-* ]] && opts="--disable-freetype"
        (cd "${src}/${dep%%:*}" && ./configure --prefix="${XVFB_PREFIX}" ${opts} \
            && make -j4 && make install) || return 1
    done
    mkdir -p "${src}/xorg-server"
    curl --http1.1 -fSL --retry 2 --retry-all-errors \
        -o "${src}/xorg-server.tar.gz" \
        "https://www.x.org/releases/individual/xserver/xorg-server-1.20.14.tar.gz" || return 1
    tar -xf "${src}/xorg-server.tar.gz" --strip-components=1 -C "${src}/xorg-server" || return 1
    # xkb data comes from the xkeyboard-config package; xkbcomp is the one built above
    (cd "${src}/xorg-server" && ./configure --prefix="${XVFB_PREFIX}" \
        CFLAGS="${CFLAGS:+$CFLAGS }-O2 -g -Wno-array-bounds -Wno-error" \
        --with-xkb-path=/usr/share/X11/xkb --with-xkb-bin-directory="${XVFB_PREFIX}/bin" \
        --enable-xvfb --disable-xorg --disable-xnest --disable-xephyr --disable-xwayland \
        --disable-glx --disable-dri --disable-dri2 --disable-dri3 --disable-glamor \
        --disable-libdrm --disable-config-udev --disable-secure-rpc --disable-docs \
        --disable-unit-tests --with-sha1=libcrypto \
        && make -j4 && make install xkbcompileddir="${XVFB_PREFIX}/share/X11/xkb/compiled") || return 1
    [ -x "${XVFB_PREFIX}/bin/Xvfb" ] || return 1
    rm -rf "${src}"
}

export PKG_CONFIG_PATH="${XVFB_PREFIX}/lib/pkgconfig:${XVFB_PREFIX}/share/pkgconfig:${PKG_CONFIG_PATH:-}"
export LD_LIBRARY_PATH="${XVFB_PREFIX}/lib:${LD_LIBRARY_PATH:-}"

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
