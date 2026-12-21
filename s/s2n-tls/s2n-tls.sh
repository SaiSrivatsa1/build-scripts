#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : s2n-tls
# Version       : v1.3.27
# Source repo   : https://github.com/aws/s2n-tls
# Tested on     : UBI:9.8
# Language      : C/C++
# Script License: Apache License, Version 2 or later
# Maintainer    : Keerthana G R <Keerthana.G.R@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - C99 TLS/SSL library built with cmake
#   - custom_install() publishes the artifact and wraps it in a shim wheel
#   - s2n-tls has no pyproject.toml or setup.py, so the default build fails
#   - License is Apache-2.0
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="s2n-tls"
PACKAGE_VERSION="${1:-v1.3.27}"
PACKAGE_URL="https://github.com/aws/s2n-tls"

# OPTIONAL: Build configuration
PROVIDES_ARTIFACT="s2n-tls"
ARTIFACT_VERSION="${PACKAGE_VERSION#v}"
ARTIFACT_VERSION="${ARTIFACT_VERSION//_/.}"
LICENSE_SPDX="Apache-2.0"

# REQUIRED: Dependencies
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"

    # Configure, build and install into the artifact prefix
    cmake -B _build -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="${prefix}" -DBUILD_SHARED_LIBS=ON
    cmake --build _build -j"$(nproc)"
    cmake --install _build

    # Publish the artifact for consumers
    _cleanup_artifact "${prefix}"
    _copy_license "${prefix}"
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"

    # Wrap the installed prefix in a setuptools shim so the wheel ships the
    # shared objects and headers alongside the Python package marker
    local staging="${PWD}/staging"
    rm -rf "${staging}"
    mkdir -p "${staging}/s2n_tls"

    # Copy the entire installed tree into the package subdirectory
    cp -r "${prefix}/." "${staging}/s2n_tls/"
    rm -f "${staging}/s2n_tls/env.sh" "${staging}/s2n_tls/manifest.json"
    touch "${staging}/s2n_tls/__init__.py"

    # Place the licence inside the package so it ships in the wheel
    _copy_license "${staging}/s2n_tls"

    # Install static packaging files from SCRIPT_DIR (read-only bind-mount)
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/pyproject.toml" "${staging}/pyproject.toml"
    cp "${SCRIPT_DIR}/MANIFEST.in"    "${staging}/MANIFEST.in"

    # Build the wheel into dist/ where the template will find it
    python -m build --no-isolation --wheel --outdir "${PWD}/dist" "${staging}"
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    # tests/pems/rsa_2048_pkcs1_cert.pem (S2N_DEFAULT_TEST_CERT_CHAIN) is signed with
    # sha1WithRSAEncryption, which the RHEL 9 DEFAULT crypto policy rejects on any
    # architecture ("Certificate is untrusted" in s2n_x509_validator_test and
    # s2n_mutual_auth_test); re-allow SHA-1 signatures for this ctest run only.
    # Exclude s2n_override_openssl_random_test: hardcoded OpenSSL 1.1.1 DRBG test vector
    # fails under OpenSSL 3.0+ on RHEL 9 (https://github.com/aws/s2n-tls/issues).
    OPENSSL_CONF="${SCRIPT_DIR}/openssl-allow-sha1.cnf" \
        ctest --test-dir _build --output-on-failure --parallel "$(nproc)" \
              -E "s2n_override_openssl_random_test"
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
