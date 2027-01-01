#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : ruamel.yaml.clib
# Version       : 0.2.12
# Source repo   : https://sourceforge.net/projects/ruamel-yaml-clib/
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : Python/C
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds the checksum-verified 0.2.12 sdist and native YAML parser/emitter extension.
#   - Applies the Python 3.14 ast.Constant packaging compatibility fix.
#   - Checks installed parsing, emitting, Unicode round trips and malformed input via ruamel.yaml.
#   - The release sdist has no upstream test suite; upstream license: MIT.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="ruamel.yaml.clib"
PACKAGE_VERSION="${1:-0.2.12}"
[[ "${PACKAGE_VERSION}" == "0.2.12" ]] || exit 64
PACKAGE_URL="https://files.pythonhosted.org/packages/20/84/80203abff8ea4993a87d823a5f632e4d92831ef75d404c9fc78d0176d2b5/ruamel.yaml.clib-0.2.12.tar.gz"
CLONE_DIR="ruamel.yaml.clib"
NOARCH=false
BUILD_WHEEL=false
LICENSE_SPDX="MIT"
RH_DEP_PKGS="git gcc gcc-c++ make curl gzip tar pkgconfig openssl-devel python3-devel python3-pip"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""
release_source() {
    local source archive
    source="$(mktemp -d)" || return 1
    archive="${source}/package.tar.gz"
    curl --fail --location --silent --show-error --retry 3 --output "${archive}" 'https://files.pythonhosted.org/packages/20/84/80203abff8ea4993a87d823a5f632e4d92831ef75d404c9fc78d0176d2b5/ruamel.yaml.clib-0.2.12.tar.gz' || return 1
    echo '6c8fbb13ec503f99a91901ab46e0b07ae7941cd527393187039aec586fdfd36f  '"${archive}" | sha256sum --check || return 1
    mkdir "${source}/unpacked" || return 1
    tar xzf "${archive}" -C "${source}/unpacked" --strip-components=1 || return 1
    mkdir -p "${OUTPUT_DIR}/native-tests" || return 1
    echo '6c8fbb13ec503f99a91901ab46e0b07ae7941cd527393187039aec586fdfd36f' > "${OUTPUT_DIR}/native-tests/source-sha256"
    cd "${source}/unpacked" || return 1
}
pre_clone() { clone_repository() { release_source || report_clone_fail; }; }

pre_build() {
    if [[ "$(python -c 'import sys; print(sys.version_info.minor)')" == 14 ]]; then
        git apply "${SCRIPT_DIR}/python314-setup.patch" || return 1
        python -m pip install 'Cython==3.1.6' || return 1
        cython -3 _ruamel_yaml.pyx || return 1
    fi
    python -m pip install 'setuptools>=68,<81' 'wheel>=0.41,<0.46'
}
custom_install() { python -m build --wheel --no-isolation --outdir dist; }
pre_test() { python -m pip install --no-deps 'ruamel.yaml==0.18.10'; }
custom_test_command() { python -I "${SCRIPT_DIR}/verify.py" "${OUTPUT_DIR}"; }
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
