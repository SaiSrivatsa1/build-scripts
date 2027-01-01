#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : tokenizers
# Version       : 0.21.0
# Source repo   : https://github.com/huggingface/tokenizers
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : Rust/Python
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds the upstream abi3 Python extension with Rust 1.89.0 and Maturin.
#   - Runs upstream core Rust, Python and binding Rust tests with pinned lockfiles.
#   - Recorded tests used a prepared s390x PyArrow 23.0.1, NumPy and pandas wheelhouse.
#   - Requires datasets 4.8.4; dependency-environment provisioning is separate; upstream license: Apache-2.0.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="tokenizers"
PACKAGE_VERSION="${1:-0.21.0}"
[[ "${PACKAGE_VERSION}" == "0.21.0" ]] || exit 64
PACKAGE_URL="https://github.com/huggingface/tokenizers"
CLONE_DIR="tokenizers"
NOARCH=false
BUILD_WHEEL=false
LICENSE_SPDX="Apache-2.0"
RH_DEP_PKGS="git gcc gcc-c++ make wget curl gzip tar pkgconfig openssl-devel python3-devel python3-pip"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""
pre_clone() { PACKAGE_VERSION="v0.21.0"; }
rust_setup() {
    if [[ -f /opt/rust/cargo/env ]]; then source /opt/rust/cargo/env; fi
    if [[ -f "${HOME}/.cargo/env" ]]; then source "${HOME}/.cargo/env"; fi
    export RUSTUP_TOOLCHAIN=1.89.0
    export CARGO_BUILD_JOBS=2
    export CARGO_PROFILE_DEV_DEBUG=0 CARGO_PROFILE_TEST_DEBUG=0
    export PYO3_USE_ABI3_FORWARD_COMPATIBILITY=1
}
pre_build() {
    [[ "$(git rev-parse HEAD)" == cf102e67258a683e393db8578120327553b52ca7 ]] || return 1
    rust_setup || return 1
    rustup toolchain install 1.89.0 --profile minimal --no-self-update || return 1
    python -m pip install 'maturin>=1.7,<2'
}
custom_install() {
    local output="${PWD}/dist"
    mkdir -p "${output}" || return 1
    (cd bindings/python && python -m maturin build --locked --release --strip --interpreter python --out "${output}")
}
custom_test_command() {
    rust_setup || return 1
    # Upstream binding Rust tests embed Python, which needs a shared libpython.
    for candidate in /usr/bin/python3.12 /usr/bin/python3; do
        if [[ -x "${candidate}" ]] && "${candidate}" -c 'import sys,sysconfig;sys.exit(not sysconfig.get_config_var("Py_ENABLE_SHARED"))'; then
            export PYO3_PYTHON="${candidate}"
            break
        fi
    done
    python "${SCRIPT_DIR}/verify.py" "${OUTPUT_DIR}"
}
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
