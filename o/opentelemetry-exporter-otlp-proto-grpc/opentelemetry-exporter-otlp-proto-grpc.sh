#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : opentelemetry-exporter-otlp-proto-grpc
# Version       : v1.39.1
# Source repo   : https://github.com/open-telemetry/opentelemetry-python
# Tested on     : RHEL 9.8
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Pranjal-Patidar1 <pranjal.patidar1@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
#                 platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - The repo is a monorepo whose root pyproject.toml is a uv workspace file
#     (no [build-system]), so "python -m build ." at the root fails. post_clone()
#     copies the real package's pyproject.toml, README and src/ from
#     exporter/opentelemetry-exporter-otlp-proto-grpc/ to the repo root, so
#     the template builds, scans (SBOM/CVE) and ships the REAL wheel.
#   - NOARCH=false: with NOARCH=true the template runs
#     "pip install opentelemetry-exporter-otlp-proto-grpc==<ver>" up front,
#     which pulls in the latest grpcio and fails on s390x.
#   - The built wheel depends on grpcio, which has no s390x wheel on PyPI.
#     pre_build()/pre_test() compile a pinned grpcio first (in the active venv)
#     so that installing the built wheel finds the dependency already satisfied.
#     The compiled grpcio wheel is also copied to /output for reuse.
#   - The test suite imports opentelemetry.test.* which lives in
#     tests/opentelemetry-test-utils/ (not tests-common or tests_common).
#     custom_test_command() installs it from that path.
#   - grpcio has no pre-built s390x wheel on PyPI and must be compiled from
#     source.  The version is pinned per Python version:
#       * Python ≤ 3.13: grpcio>=1.65.0,<1.71.0 — opentelemetry-proto==1.39.1
#         requires protobuf>=5.0, which uses upb 5.x ABI; grpcio>=1.65.0 was
#         also compiled against upb 5.x, so both share the same global upb
#         state and do not segfault.  grpcio 1.65+ uses C++ exception syntax
#         in tls_security_connector.cc, but our -fexceptions flag overrides
#         grpcio's own -fno-exceptions so it compiles cleanly on GCC 13.
#         (grpcio==1.64.1 used upb 4.x, conflicting with protobuf 5.x → SIGSEGV)
#       * Python ≥ 3.14: grpcio>=1.71.0,<1.73.0 — Python 3.14 ABI support
#         landed in 1.71.0.
#   - GRPC_PYTHON_BUILD_SYSTEM_OPENSSL/ZLIB: use system libs, avoids duplicate
#     symbols from bundled boringssl/zlib.
#   - GRPC_PYTHON_DISABLE_LIBC_COMPATIBILITY: skip libc-version probing on RHEL 9.
#   - GRPC_PYTHON_CFLAGS includes -fexceptions appended last so it overrides
#     grpcio's own -fno-exceptions that is injected by its setup.py.
#   - pytest is invoked via python -c with os._exit() (after flushing stdout and
#     stderr, otherwise the final "N passed in Xs" summary stays in the buffer
#     and never reaches the log) to avoid segmentation
#     fault during Python interpreter shutdown / C extension finalization
#     (grpcio C-core background threads) on s390x.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="opentelemetry-exporter-otlp-proto-grpc"
PACKAGE_VERSION="${1:-v1.39.1}"
PACKAGE_URL="https://github.com/open-telemetry/opentelemetry-python"
NOARCH="false"
CLONE_DIR="opentelemetry-python"

RH_DEP_PKGS="git gcc gcc-c++ python3-devel python3-pip openssl-devel zlib-devel"
DEB_DEP_PKGS="git gcc g++ python3-dev python3-pip python3-venv libssl-dev zlib1g-dev"
SLES_DEP_PKGS="git gcc gcc-c++ python3-devel python3-pip libopenssl-devel zlib-devel"

post_clone() {
    # Make the repo root build the real package: copy the sub-package's build
    # definition and sources to the root (the tests/ tree stays where it is).
    local pkg_dir=/workspace/opentelemetry-python/exporter/opentelemetry-exporter-otlp-proto-grpc
    local root=/workspace/opentelemetry-python
    cp "${pkg_dir}/pyproject.toml" "${root}/pyproject.toml"
    cp "${pkg_dir}"/README.* "${root}/"
    rm -rf "${root}/src"
    cp -r "${pkg_dir}/src" "${root}/src"
}

build_grpcio() {
    # Select grpcio pin based on Python version.
    # grpcio>=1.65.0 uses upb 5.x (same as protobuf>=5.0 that opentelemetry-
    # proto==1.39.1 requires).  grpcio==1.64.1 used upb 4.x, which conflicts
    # with protobuf 5.x's google._upb._message and causes a segfault.
    # grpcio 1.65+ uses C++ exception syntax in tls_security_connector.cc, but
    # our GRPC_PYTHON_CFLAGS=-fexceptions overrides -fno-exceptions on GCC 13.
    # Python 3.14 ABI support arrived in grpcio 1.71.0.
    PY_MINOR=$(python -c "import sys; print(sys.version_info.minor)")
    if [ "${PY_MINOR}" -ge 14 ]; then
        GRPCIO_SPEC="grpcio>=1.71.0,<1.73.0"
    else
        GRPCIO_SPEC="grpcio>=1.65.0,<1.71.0"
    fi

    # Build grpcio from source with flags that work on s390x / GCC-13:
    #   GRPC_PYTHON_BUILD_SYSTEM_OPENSSL/ZLIB — use system libs
    #   GRPC_PYTHON_DISABLE_LIBC_COMPATIBILITY — skip libc probing on RHEL 9
    #   GRPC_PYTHON_CFLAGS — -fexceptions last, overrides grpcio's -fno-exceptions
    # The compiled wheel is kept in /output/deps (a subdirectory, so the
    # template does not treat it as the package wheel) and exposed to every
    # later pip call (build venv, test venv) via PIP_FIND_LINKS.
    mkdir -p /output/deps
    export PIP_FIND_LINKS=/output/deps
    # Constrain grpcio for every later pip call (including the template's own
    # install of the built wheel). Without this, the wheel's "grpcio>=1.63.2"
    # dependency resolves to the newest PyPI sdist (1.84.0), which pip prefers
    # over the prebuilt 1.70.0 wheel and then fails to compile on s390x.
    echo "${GRPCIO_SPEC}" > /output/deps/constraints.txt
    export PIP_CONSTRAINT=/output/deps/constraints.txt
    # Reuse the wheel if a previous phase already compiled it (it is built
    # once per run; the build and test phases share /output/deps).
    if ls /output/deps/grpcio-*.whl >/dev/null 2>&1; then
        return 0
    fi
    GRPC_PYTHON_BUILD_SYSTEM_OPENSSL=1 \
    GRPC_PYTHON_BUILD_SYSTEM_ZLIB=1 \
    GRPC_PYTHON_DISABLE_LIBC_COMPATIBILITY=1 \
    GRPC_PYTHON_CFLAGS="-Wno-error -Wno-stringop-overflow -Wno-maybe-uninitialized -Wno-return-type -fexceptions" \
        pip wheel --no-deps -w /output/deps "${GRPCIO_SPEC}"
}

pre_build() {
    # The template builds with "python -m build --no-isolation", so the
    # package's build backend (hatchling, see its pyproject.toml) must already
    # be present in the build venv.
    pip install hatchling

    # Compile grpcio first so that installing the wheel built from this
    # checkout (which depends on grpcio) never falls back to a PyPI sdist build.
    build_grpcio
    pip install "${GRPCIO_SPEC}"
}

custom_test_command() {
    # Runs in the test venv: install the prebuilt grpcio wheel (PIP_FIND_LINKS
    # still points at /output/deps), then the remaining pinned dependencies.
    build_grpcio
    pip install "${GRPCIO_SPEC}"
    pip install \
        "opentelemetry-api==1.39.1" \
        "opentelemetry-sdk==1.39.1" \
        "opentelemetry-proto==1.39.1" \
        "opentelemetry-exporter-otlp-proto-common==1.39.1" \
        "googleapis-common-protos~=1.57" \
        "typing-extensions>=4.6.0"

    # Install opentelemetry.test.* utilities from tests/opentelemetry-test-utils/
    # in the monorepo. The tests import opentelemetry.test.mock_test_classes,
    # opentelemetry.test.spantestutil, opentelemetry.test.metrictestutil etc.
    pip install --no-deps ./tests/opentelemetry-test-utils

    # Force pure-Python protobuf implementation to prevent symbol/ABI conflicts
    # between grpcio's bundled upb runtime and protobuf's C extension (google._upb._message)
    # on s390x which results in a segmentation fault during proto import.
    export PROTOCOL_BUFFERS_PYTHON_IMPLEMENTATION=python

    # The template sets CWD to /workspace/opentelemetry-python (the clone dir).
    # The tests live at exporter/opentelemetry-exporter-otlp-proto-grpc/tests/
    # relative to that directory.
    # Use python -c with os._exit(pytest.main(...)) to bypass C extension teardown
    # in grpcio during Py_Finalize() which causes a SIGSEGV after test completion.
    # os._exit() does not flush Python's buffers, and stdout is block-buffered
    # when redirected to a log, so flush explicitly or the pytest summary line
    # (passed/failed counts) is lost.
    python -c "import pytest, os, sys; rc = pytest.main(['exporter/opentelemetry-exporter-otlp-proto-grpc/tests/', '-v']); sys.stdout.flush(); sys.stderr.flush(); os._exit(int(rc))"
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
