#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : grpcio
# Version       : v1.67.1
# Source repo   : https://github.com/grpc/grpc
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
# PACKAGE_VERSION defaults to v1.67.1, overridable as $1
# =============================================================================
PACKAGE_NAME="grpcio"
PACKAGE_VERSION="${1:-v1.67.1}"
PACKAGE_URL="https://github.com/grpc/grpc"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
CLONE_DIR="grpc"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building grpcio
# =============================================================================
RH_DEP_PKGS="gcc gcc-c++ git make python3-devel python3-pip openssl-devel"
DEB_DEP_PKGS="gcc g++ git make libssl-dev python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="gcc gcc-c++ git make openssl-devel python3-devel python3-pip"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
SETUPTOOLS_VERSION="==70.1.1"

# =============================================================================
# CALLBACK: post_clone
# Initialise required git submodules before the build phase
# =============================================================================
post_clone() {
    log_info "Applying patch for s390x GCD overflow fix..."
    local PATCH_FILE="${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    local PATCH_URL="https://raw.githubusercontent.com/linux-on-ibm-z/build-scripts/main/g/grpcio/patches/grpcio.patch"

    if [[ -f "$PATCH_FILE" ]]; then
        log_info "Applying local patch from ${PATCH_FILE}..."
        git apply "$PATCH_FILE"
    else
        log_info "Fetching patch from ${PATCH_URL}..."
        curl -sSL "$PATCH_URL" | git apply -
    fi
}

# =============================================================================
# CALLBACK: pre_build
# Install build tooling
# =============================================================================
pre_build() {
    log_info "Installing build dependencies..."
    pip install Cython
}

# =============================================================================
# CALLBACK: custom_install
# Build the grpcio wheel and install it
# =============================================================================
custom_install() {
    log_info "Setting gRPC build flags..."
    export GRPC_PYTHON_BUILD_SYSTEM_OPENSSL=1
    export GRPC_PYTHON_BUILD_SYSTEM_ZLIB=1
    export GRPC_PYTHON_BUILD_WITH_CYTHON=1
    export CPPFLAGS="-isystem /usr/include/openssl ${CPPFLAGS:-}"
    export CFLAGS="-isystem /usr/include/openssl ${CFLAGS:-}"

    log_info "Building grpcio wheel..."
    # Remove any wheels left by a previous run (e.g. a different Python version)
    # so that the pip install below only sees the wheel built for this invocation.
    rm -f ./dist/*.whl

    # Install build requirements (includes cython>=3.0.0) into the current env.
    pip install -r requirements.txt

    # Use current env without PEP-517 isolation so Cython is available to setup.py
    # and prevents missing Cython source generation failures ("Extensions poisoned").
    pip wheel . -w ./dist --no-build-isolation

    log_info "Installing built grpcio wheel..."
    pip install ./dist/*.whl
}

# =============================================================================
# CALLBACK: pre_test
# Install test dependencies into test venv
# =============================================================================
pre_test() {
    log_info "Installing test dependencies..."

    # Install Cython in the test venv. gRPC's test runner rebuilds Python
    # components in this environment.
    export GRPC_PYTHON_BUILD_SYSTEM_OPENSSL=1
    export GRPC_PYTHON_BUILD_SYSTEM_ZLIB=1
    export GRPC_PYTHON_BUILD_WITH_CYTHON=1
    export CPPFLAGS="-isystem /usr/include/openssl ${CPPFLAGS:-}"
    export CFLAGS="-isystem /usr/include/openssl ${CFLAGS:-}"

    pip install Cython
}

# =============================================================================
# CALLBACK: custom_test_command
# Run the grpcio test suite using run_tests.py
# =============================================================================
custom_test_command() {
    log_info "Setting up gRPC test environment..."

    # These must be exported here (not only in pre_test) because the template
    # runs pre_test() in a subshell; those exports do not survive into this scope.
    export GRPC_PYTHON_BUILD_SYSTEM_OPENSSL=1
    export GRPC_PYTHON_BUILD_SYSTEM_ZLIB=1
    export GRPC_PYTHON_BUILD_WITH_CYTHON=1
    export CPPFLAGS="-isystem /usr/include/openssl ${CPPFLAGS:-}"
    export CFLAGS="-isystem /usr/include/openssl ${CFLAGS:-}"

    PYTHON_VERSION=$(python3 -V 2>&1 | awk '{split($2,a,"."); print a[1]"."a[2]}')

    # Step 1: Install required dependencies and modules to run tests
    pip install "opentelemetry-api>=1.21.0" "opentelemetry-sdk>=1.25.0" \
        "opentelemetry-resourcedetector-gcp>=1.6.0a0" "oauth2client>=1.4.7" \
        "setuptools==70.1.1" "zope-event<5.0"
    ./tools/distrib/install_all_python_modules.sh

    # Step 2: Create local bin dir and symlink to the chosen Python binary
    PY_DIR="py${PYTHON_VERSION/./}"
    mkdir -p "$PY_DIR/bin"
    ln -sf "$(which python3)" "$PY_DIR/bin/python"

    # Step 3: Extract version info and paths
    VENV_PATH=$(python3 -c "import sys; print(sys.prefix)")
    SITE_PACKAGES=$(python3 -c "import site; print(':'.join(site.getsitepackages()))")

    # Step 4: Export environment variables
    export VIRTUAL_ENV="$VENV_PATH"
    export PYTHONPATH="$SITE_PACKAGES:$VENV_PATH/lib/python$PYTHON_VERSION/site-packages:$VENV_PATH/lib64/python$PYTHON_VERSION/site-packages:$PYTHONPATH"

    # Step 5: Run the full suite with one test job per container. The runner
    # otherwise uses the host CPU count in every Python-version container,
    # oversubscribing shared CI hosts and aggravating timing-sensitive tests.
    log_info "Running the full test suite via run_tests.py (one test job)..."
    tools/run_tests/run_tests.py -l python -c dbg --compiler "python$PYTHON_VERSION" -j 1
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
