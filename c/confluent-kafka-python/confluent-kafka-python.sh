#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : confluent-kafka-python
# Version       : v2.12.2
# Source repo   : https://github.com/confluentinc/confluent-kafka-python
# Tested on     : UBI:9.6
# Language      : Python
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
# PACKAGE_VERSION defaults to v2.12.2, overridable as $1
# =============================================================================
PACKAGE_NAME="confluent-kafka-python"
PACKAGE_VERSION="${1:-v2.12.2}"
PACKAGE_URL="https://github.com/confluentinc/confluent-kafka-python"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building confluent-kafka-python
# =============================================================================
# librdkafka needs a C/C++ toolchain and OpenSSL/SASL/zlib/curl development headers.
RH_DEP_PKGS="gcc gcc-c++ git make pkgconf-pkg-config python3-devel python3-pip cyrus-sasl-devel libcurl-devel openssl-devel zlib-devel"
DEB_DEP_PKGS="gcc g++ git libcurl4-openssl-dev libsasl2-dev libssl-dev make pkg-config python3-dev python3-pip python3-venv zlib1g-dev"
SLES_DEP_PKGS="cyrus-sasl-devel gcc gcc-c++ git libcurl-devel make openssl-devel pkgconf-pkg-config python3-devel python3-pip zlib-devel"

# =============================================================================
# OPTIONAL: Build configuration
# PyPI install/wheel name differs from the repository name.
# =============================================================================
PYPI_NAME="confluent-kafka"
# confluent-kafka-python 2.12.2 requires librdkafka 2.12.1 or later. Pin the
# matching release instead of building master, whose current behavior differs.
LIBRDKAFKA_VERSION="v2.12.1"
# librdkafka is installed under $HOME/local. Export these paths before sourcing
# python.sh because its build hooks run in subshells.
LIBRDKAFKA_PREFIX="${HOME}/local"

# =============================================================================
# CALLBACK: post_clone
# Backport two post-v2.12.2 fixes required by this build:
# - parse Producer.purge boolean arguments correctly on big-endian systems;
# - avoid a NewTopic cleanup use-after-borrow after invalid config input,
#   which otherwise segfaults the Admin API test suite.
# =============================================================================
post_clone() {
    local PATCH_FILE="${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    local PATCH_URL="https://raw.githubusercontent.com/linux-on-ibm-z/build-scripts/main/c/confluent-kafka-python/patches/${PACKAGE_NAME}.patch"

    if [[ -f "${PATCH_FILE}" ]]; then
        log_info "Applying local patch from ${PATCH_FILE}..."
        git apply "${PATCH_FILE}"
    else
        log_info "Fetching patch from ${PATCH_URL}..."
        curl -sSL "${PATCH_URL}" | git apply -
    fi
}

# =============================================================================
# CALLBACK: pre_build
# Build and install librdkafka before compiling the Python extension.
# =============================================================================
pre_build() {
    local librdkafka_dir="${HOME}/src/librdkafka"

    rm -rf "${librdkafka_dir}"
    mkdir -p "$(dirname "${librdkafka_dir}")"
    git clone https://github.com/confluentinc/librdkafka.git "${librdkafka_dir}"

    pushd "${librdkafka_dir}"
    git checkout "${LIBRDKAFKA_VERSION}"
    ./configure --prefix="${LIBRDKAFKA_PREFIX}"
    make -j"$(nproc)"
    make install
    popd
}

# =============================================================================
# CALLBACK: pre_test
# The rules test dependencies include Tink, which requires Bazel to build on
# =============================================================================
# s390x. Install the core and Avro test dependencies for the test scope below.
pre_test() {
    pip install -r requirements/requirements-tests.txt -r requirements/requirements-avro.txt
}

# =============================================================================
# CALLBACK: custom_test_command
# Integration tests need a Kafka broker; schema-registry tests need optional
# =============================================================================
# rules dependencies, including Tink and its unavailable Bazel build toolchain.
# Disable coverage plugin to avoid C-extension conflicts on s390x.
custom_test_command() {
    python -m pytest -p no:cov -v --ignore=tests/integration --ignore=tests/schema_registry
}

export CFLAGS="-I${LIBRDKAFKA_PREFIX}/include${CFLAGS:+ ${CFLAGS}}"
export LDFLAGS="-L${LIBRDKAFKA_PREFIX}/lib${LDFLAGS:+ ${LDFLAGS}}"
export PKG_CONFIG_PATH="${LIBRDKAFKA_PREFIX}/lib/pkgconfig${PKG_CONFIG_PATH:+:${PKG_CONFIG_PATH}}"
export LD_LIBRARY_PATH="${LIBRDKAFKA_PREFIX}/lib${LD_LIBRARY_PATH:+:${LD_LIBRARY_PATH}}"

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
