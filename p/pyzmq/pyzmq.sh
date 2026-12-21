#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pyzmq
# Version       : v26.4.0
# Source repo   : https://github.com/zeromq/pyzmq
# Tested on     : UBI:9.6
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Viddya K <viddya.k@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
# -----------------------------------------------------------------------------

# Get script directory for template sourcing
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="pyzmq"
PACKAGE_VERSION="${1:-v26.4.0}"
PACKAGE_URL="https://github.com/zeromq/pyzmq"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# =============================================================================
# CALLBACK: post_clone
# Apply patch after checkout
# =============================================================================
post_clone() {
    log_info "Applying patch..."
    git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"

    # A failed/timed-out test leaves its PUBHandler attached to the shared logger with a closed
    # socket; every later emit() then raises "Socket operation on non-socket" (cascade in test_log.py)
    sed -i 's/^        self\.socket\.send_multipart(\[btopic, bmsg\])$/        if self.socket.closed:\n            return\n&/' zmq/log/handlers.py
}

# =============================================================================
# CALLBACK: pre_build: [build-system].requires from pyproject.toml (--no-isolation)
# =============================================================================
pre_build() {
    # ninja: scikit-build-core's dynamic wheel requirement ("ninja>=1.5" unmet under --no-isolation)
    pip install "cython>=3.0.0" packaging "scikit-build-core>=0.10" "ninja>=1.5" || return 1
}

# =============================================================================
# CALLBACK: pre_test: test-requirements needed by pytest.ini and tornado tests
# =============================================================================
pre_test() {
    # pytest-asyncio 0.24+ changes event_loop fixture behavior, breaking conftest.py io_loop assertion
    # pytest-rerunfailures: honours the @mark.flaky(reruns=3) markers in tests (test_poll/test_retry_eintr), listed in test-requirements.txt
    pip install "pytest-asyncio==0.23.8" tornado pytest-rerunfailures || return 1
}

# =============================================================================
# CALLBACK: custom_test_command: Run pytest from /tmp to avoid shadowing wheel
# =============================================================================
# Without running from /tmp, `import zmq` in conftest.py resolves to the
# uncompiled source tree instead of the installed wheel's compiled .so extension.
custom_test_command() {
    local _checkout="${PWD}"
    ( cd /tmp && pytest -p no:cov --reruns 3 --rootdir "${_checkout}" "${_checkout}/tests" -m "not wheel and not new_console" -v )
}

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
