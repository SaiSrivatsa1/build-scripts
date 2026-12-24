#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : grpc-cpp
# Version       : v1.54.3
# Source repo   : https://github.com/grpc/grpc.git
# Tested on     : UBI:9.6
# Language      : C/C++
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
# PACKAGE_VERSION defaults to v1.54.3, overridable as $1
# =============================================================================
PACKAGE_NAME="grpc-cpp"
PACKAGE_VERSION="${1:-v1.54.3}"
PACKAGE_URL="https://github.com/grpc/grpc.git"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
PROVIDES_ARTIFACT="grpc-cpp"
ARTIFACT_VERSION="${PACKAGE_VERSION#loz_}"
ARTIFACT_VERSION="${ARTIFACT_VERSION#v}"
LICENSE_SPDX="Apache-2.0"

# =============================================================================
# REQUIRED: Dependencies
# System packages needed for building grpc-cpp
# =============================================================================
RH_DEP_PKGS="cmake git gcc-toolset-13 ninja-build openssl-devel pkg-config zlib-devel"
DEB_DEP_PKGS="cmake git gcc g++ ninja-build libssl-dev pkg-config zlib1g-dev"
SLES_DEP_PKGS="cmake git gcc gcc-c++ ninja libopenssl-devel pkg-config zlib-devel"

# =============================================================================
# OPTIONAL: Build configuration
# =============================================================================
BUILD_WHEEL=false

# =============================================================================
# custom_install: Build gRPC C++ SDK and wrap as a Python wheel
# =============================================================================
custom_install() {
    local staging sdk_prefix artifact pc
    local source="${PWD}"
    local -a arch_flags=()
    if [[ "$(uname -m)" == s390x ]]; then
        arch_flags=(-DCMAKE_C_FLAGS=-march=z14 -DCMAKE_CXX_FLAGS=-march=z14)
    fi

    unset CMAKE_ARGS
    staging="$(mktemp -d "${source}/sdk-wheel.XXXXXX")" || return 1
    sdk_prefix="${staging}/local/grpccpp"
    mkdir -p "${sdk_prefix}" || return 1

    # The V2 checkout initializes the dependency commits pinned by gRPC.
    build_sdk_component "${source}" \
        -DBUILD_SHARED_LIBS=ON -DgRPC_INSTALL=ON -DgRPC_BUILD_TESTS=ON \
        -DgRPC_CARES_PROVIDER=module -DgRPC_PROTOBUF_PROVIDER=module \
        -DgRPC_SSL_PROVIDER=package -DgRPC_ZLIB_PROVIDER=package \
        -DgRPC_ABSL_PROVIDER=module -DgRPC_RE2_PROVIDER=module \
        -Dprotobuf_BUILD_SHARED_LIBS=ON || return 1

    for pc in "${sdk_prefix}"/lib/pkgconfig/*.pc; do
        [[ -f "${pc}" ]] || continue
        sed -i 's|^prefix=.*|prefix=${pcfiledir}/../..|' "${pc}" || return 1
    done

    _copy_license "${sdk_prefix}"
    touch "${sdk_prefix}/__init__.py" &&
    cp "${SCRIPT_DIR}/pyproject.toml" "${SCRIPT_DIR}/setup.py" "${staging}/" &&
    GRPC_CPP_VERSION="${ARTIFACT_VERSION}" python -m build --no-isolation --wheel \
        --outdir "${source}/dist" "${staging}" || return 1

    artifact="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")" || return 1
    mkdir -p "${artifact}" && cp -a "${sdk_prefix}/." "${artifact}/" || return 1
    _generate_env_sh "${artifact}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}" &&
    generate_artifact_manifest "${artifact}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"
}

# =============================================================================
# post_build: Switch to a fresh test environment
# =============================================================================
post_build() {
    local test_dir
    test_dir="$(mktemp -d "${PWD}/sdk-test.XXXXXX")" && cd "${test_dir}"
}

# =============================================================================
# custom_test_command: Smoke-test the installed gRPC C++ SDK
# =============================================================================
custom_test_command() {
    local sdk library
    # `python -m pip` installs into the same interpreter that queries the metadata below;
    # bare `pip` here belongs to python3.13 while `python` is 3.12.
    python -m pip install --no-index --find-links "${OUTPUT_DIR}" "grpc-cpp==${ARTIFACT_VERSION}" || return 1

    sdk="$(python -c 'from importlib.metadata import distribution; print(distribution("grpc-cpp").locate_file("grpccpp"))')" || return 1
    for library in grpc grpc++ grpc_unsecure grpc++_unsecure gpr; do
        [[ -f "${sdk}/lib/lib${library}.so" ]] || {
            echo "Missing SDK library lib${library}.so" >&2
            return 1
        }
    done
    [[ -f "${sdk}/include/grpc/grpc.h" && -f "${sdk}/include/grpcpp/grpcpp.h" ]] || return 1

    printf 'syntax = "proto3";\nmessage Request {}\nservice Smoke {\n  rpc Call(Request) returns (Request);\n}\n' > smoke.proto || return 1
    "${sdk}/bin/protoc" --proto_path=. --cpp_out=. --grpc_out=. \
        --plugin="protoc-gen-grpc=${sdk}/bin/grpc_cpp_plugin" smoke.proto || return 1

    cat > main.cc <<'CPP'
#include <grpcpp/grpcpp.h>
#include "smoke.grpc.pb.h"

int main() {
    auto channel = grpc::CreateChannel("localhost:1", grpc::InsecureChannelCredentials());
    return Smoke::NewStub(channel) ? 0 : 1;
}
CPP
    cat > CMakeLists.txt <<'CMAKE'
cmake_minimum_required(VERSION 3.16)
project(grpc_sdk_smoke LANGUAGES CXX)
find_package(Protobuf CONFIG REQUIRED)
find_package(gRPC CONFIG REQUIRED)
add_executable(grpc_sdk_smoke main.cc smoke.pb.cc smoke.grpc.pb.cc)
target_compile_features(grpc_sdk_smoke PRIVATE cxx_std_14)
target_link_libraries(grpc_sdk_smoke PRIVATE gRPC::grpc++ protobuf::libprotobuf)
CMAKE
    cmake -S . -B build -G Ninja -DCMAKE_PREFIX_PATH="${sdk}" \
        -DgRPC_DIR="${sdk}/lib/cmake/grpc" &&
    cmake --build build --parallel 2 &&
    ./build/grpc_sdk_smoke
}

# =============================================================================
# build_sdk_component: Configure, build and install a CMake component
# =============================================================================
build_sdk_component() {
    local source="$1"
    shift
    local build_dir="${staging}/build/${source##*/}"
    cmake -S "${source}" -B "${build_dir}" -G Ninja \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_STANDARD=14 \
        -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
        -DCMAKE_INSTALL_PREFIX="${sdk_prefix}" -DCMAKE_INSTALL_LIBDIR=lib \
        -DCMAKE_PREFIX_PATH="${sdk_prefix}" \
        '-DCMAKE_INSTALL_RPATH=$ORIGIN;$ORIGIN/../lib' \
        "${arch_flags[@]}" "$@" &&
    cmake --build "${build_dir}" --target install --parallel "${CMAKE_BUILD_PARALLEL_LEVEL:-2}"
}

if [[ -d /opt/rh/gcc-toolset-13/root/usr/bin ]]; then
    export PATH="/opt/rh/gcc-toolset-13/root/usr/bin:${PATH}"
fi

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
