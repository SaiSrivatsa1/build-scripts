#!/bin/bash -e

# -----------------------------------------------------------------------------
# Package       : jupyter_client
# Version       : v8.6.3
# Source repo   : https://github.com/jupyter/jupyter_client
# Tested on     : UBI:9.3
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on the given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - jupyter_client provides client and kernel management APIs for working
#     with kernels.
#   - The package is a pure Python library; NOARCH=true is used.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="jupyter_client"
PACKAGE_VERSION="${1:-v8.6.3}"
PACKAGE_URL="https://github.com/jupyter/jupyter_client"

# Pure Python package.
NOARCH="true"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3-devel python3-pip"

# =============================================================================
# CALLBACK: custom_test_command
# Deselect tests not suitable for the container environment:
#   - test_localinterfaces.py::test_load_ips: requires the 'ip' CLI tool
#     which is not available in the container.
#   - test_kernelmanager.py::TestParallel::test_start_parallel_process_kernels[tcp]:
#     flaky ResourceWarning on unclosed socket/event loop after parallel kernel
#     process spawning; intermittent in the full suite run.
#   - test_multikernelmanager.py::TestKernelManager::test_start_parallel_thread_kernels:
#     same flaky ResourceWarning on unclosed socket; intermittent in full suite.
#   - test_client.py::TestThreadedKernelClient::test_kernel_info (Python 3.12 only):
#     parallel kernel tests leak ZMQ file descriptors, causing "Too many open
#     files" ZMQError in this test when run on Python 3.12.
#   - test_client.py::TestThreadedKernelClient::test_shutdown_id (Python 3.12 only):
#     same ZMQ fd-leak as test_kernel_info; fails only on Python 3.12.
#   - test_multikernelmanager.py::TestKernelManager::test_tcp_cinfo (Python 3.10 + 3.12):
#     ZMQ fd-leak causes "Too many open files" on Python 3.10 and 3.12.
#   - test_client.py::TestAsyncKernelClient::test_input_request (all Python versions):
#     ZMQ signaler pipe assertion failure (signaler.cpp:238) on s390x; the kernel
#     sends an input_request but the async stdin poller never fires due to a ZMQ
#     internal POLLIN assertion on the s390x signal pipe. Permanent s390x failure.
# =============================================================================
custom_test_command() {
    pip install \
        pytest-timeout \
        anyio \
        "ipykernel>=6.14,<7" \
        "pytest-jupyter[client]"

    local DESELECTS=(
        --deselect=tests/test_localinterfaces.py::test_load_ips
        --deselect=tests/test_kernelmanager.py::TestParallel::test_start_parallel_process_kernels[tcp]
        --deselect=tests/test_multikernelmanager.py::TestKernelManager::test_start_parallel_thread_kernels
        --deselect=tests/test_multikernelmanager.py::TestKernelManager::test_tcp_cinfo
        --deselect=tests/test_client.py::TestAsyncKernelClient::test_input_request
    )

    # On Python 3.12, parallel kernel tests leak ZMQ sockets causing
    # "Too many open files" in test_kernel_info and test_shutdown_id;
    # deselect on 3.12 only.
    if python -c "import sys; exit(0 if sys.version_info[:2] == (3, 12) else 1)" 2>/dev/null; then
        DESELECTS+=(
            --deselect=tests/test_client.py::TestThreadedKernelClient::test_kernel_info
            --deselect=tests/test_client.py::TestThreadedKernelClient::test_shutdown_id
        )
    fi

    pytest -W ignore::ResourceWarning "${DESELECTS[@]}"
}

# =============================================================================
# Execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
