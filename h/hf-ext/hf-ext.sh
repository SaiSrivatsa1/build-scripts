#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : hf-ext
# Version       : 1.3.2
# Source repo   : https://github.com/huggingface/xet-core
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : Rust/Python
# Script License: Apache-2.0
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Builds the hf-xet distribution and hf_xet extension from xet-core 1.3.2.
#   - Uses a pinned Rust toolchain; serial Cargo tests preserve upstream assertions.
#   - Runs Rust workspace, binding and installed-wheel checks; upstream license: Apache-2.0.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PACKAGE_NAME="hf-ext"
HFXET_REQUESTED_VERSION="${1:-1.3.2}"
PACKAGE_VERSION="${HFXET_REQUESTED_VERSION#v}"
if [[ "${PACKAGE_VERSION}" != 1.3.2 ]]; then
    printf 'Unsupported hf-ext version: %s; only 1.3.2 is supported\n' "${HFXET_REQUESTED_VERSION}" >&2
    exit 2
fi
PACKAGE_URL="https://github.com/huggingface/xet-core.git"
CLONE_DIR="hf-ext"
LICENSE_SPDX="Apache-2.0"
BUILD_WHEEL=false # custom_install builds the exact wheel tested below; no second rebuild.
RH_DEP_PKGS="git git-lfs gcc gcc-c++ make cmake openssl-devel perl python3-devel python3-pip python3.12-devel"
DEB_DEP_PKGS="git git-lfs gcc g++ make cmake libssl-dev perl python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git git-lfs gcc gcc-c++ make cmake libopenssl-devel perl python3-devel python3-pip"

pre_clone() {
    PACKAGE_VERSION="v1.3.2"
    export PACKAGE_VERSION
}

rust_environment() {
    if [[ -f /opt/rust/cargo/env ]]; then source /opt/rust/cargo/env; fi
    if [[ -f "${HOME}/.cargo/env" ]]; then source "${HOME}/.cargo/env"; fi
    command -v cargo >/dev/null || return 1
    export RUSTUP_TOOLCHAIN=1.89.0
    export CARGO_NET_GIT_FETCH_WITH_CLI=true CARGO_TERM_COLOR=never
    export CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-2}"
    export CARGO_PROFILE_RELEASE_LTO=false CARGO_PROFILE_RELEASE_CODEGEN_UNITS=16
    export CARGO_PROFILE_DEV_DEBUG=0 CARGO_PROFILE_TEST_DEBUG=0
    HFXET_BASE_RUSTFLAGS="${HFXET_BASE_RUSTFLAGS-${RUSTFLAGS-}}"
    export RUSTFLAGS="${HFXET_BASE_RUSTFLAGS} -C relocation-model=pic"
    export PYO3_PYTHON="$(command -v python)"
}

pre_build() {
    rust_environment || return 1
    rustup toolchain install 1.89.0 --profile minimal --no-self-update || return 1
    [[ "$(git rev-parse HEAD)" == e31bbb5ddb67e898ce74359b9335c15825f240b7 ]] || return 1
    git lfs version || return 1
    git lfs install --skip-repo || return 1
    python -m pip install --upgrade "maturin>=1.7,<2.0"
}

custom_install() {
    local repo_dir="${PWD}"
    rust_environment || return 1
    python "${SCRIPT_DIR}/prepare_source.py" build 1.3.2 "${OUTPUT_DIR}/test-evidence" || return 1
    rm -rf "${repo_dir}/dist"
    mkdir -p "${repo_dir}/dist" || return 1
    log_info "Building locked hf-xet 1.3.2 extension wheel..."
    (cd hf_xet && python -m maturin build --locked --release --strip -i python --out "${repo_dir}/dist") || return 1
    compgen -G "${repo_dir}/dist/*.whl" >/dev/null || return 1
    # The template repairs and installs this exact wheel in its test venv.
}

custom_test_command() {
    local evidence="${OUTPUT_DIR}/test-evidence"
    local native_python="" candidate
    rust_environment || return 1
    # SDK Python may be static-only. Use a shared system Python for unchanged
    # upstream embedding tests, and the selected SDK venv for wheel checks.
    for candidate in "${HFXET_NATIVE_PYTHON:-/usr/bin/python3.12}" /usr/bin/python3; do
        if [[ -x "${candidate}" ]] && "${candidate}" -c 'import sys,sysconfig; sys.exit(not sysconfig.get_config_var("Py_ENABLE_SHARED"))'; then
            native_python="${candidate}"
            break
        fi
    done
    [[ -n "${native_python}" ]] || { log_error "Shared Python required for upstream Rust tests"; return 1; }
    "${native_python}" "${SCRIPT_DIR}/prepare_source.py" native 1.3.2 "${evidence}" || return 1
    log_info "Running unmodified upstream workspace tests with CI features..."
    (
        unset RUSTFLAGS CARGO_ENCODED_RUSTFLAGS
        export PYO3_PYTHON="${native_python}"
        # Parallel sibling stress tests can exhaust the logging fixture's two-second window on this two-CPU builder.
        RUST_TEST_THREADS=1 cargo test --locked --verbose --no-fail-fast --features "strict git-xet-for-integration-test"
    ) 2>&1 | tee "${evidence}/workspace-tests.log"
    local workspace_status=("${PIPESTATUS[@]}")
    log_info "Running unmodified upstream hf_xet crate tests (including doc tests)..."
    (
        unset RUSTFLAGS CARGO_ENCODED_RUSTFLAGS
        export PYO3_PYTHON="${native_python}"
        cd hf_xet && cargo test --locked --verbose --no-fail-fast
    ) 2>&1 | tee "${evidence}/cargo-test.log"
    local binding_status=("${PIPESTATUS[@]}")
    python "${SCRIPT_DIR}/prepare_source.py" restore 1.3.2 "${evidence}" || return 1
    python "${SCRIPT_DIR}/record_native_tests.py" "${evidence}" \
        "${workspace_status[@]}" "${binding_status[@]}" || return 1
    log_info "Running supplemental offline checks against the installed wheel..."
    (cd /tmp && HF_HUB_OFFLINE=1 python -I "${SCRIPT_DIR}/hf_xet_smoke.py" 1.3.2 "${evidence}/installed-smoke.json")
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
