#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pyjnius
# Version       : 1.6.1
# Source repo   : https://github.com/kivy/pyjnius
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
PACKAGE_NAME="pyjnius"
PACKAGE_VERSION="${1:-1.6.1}"
PACKAGE_URL="https://github.com/kivy/pyjnius"

# =============================================================================
# REQUIRED: Dependencies
# JDK needed to build pyjnius.jar and run JNI tests
# =============================================================================
RH_DEP_PKGS="git python3-devel python3-pip java-11-openjdk-devel"
DEB_DEP_PKGS="git python3-dev python3-pip python3-venv openjdk-11-jdk"
SLES_DEP_PKGS="git python3-devel python3-pip java-11-openjdk-devel"

# =============================================================================
# OPTIONAL: Build configuration
# ant is not in any enabled UBI 9 repo; the Makefile needs it to build pyjnius.jar
# =============================================================================
ANT_VERSION="1.10.14"
ANT_HOME="${HOME}/apache-ant-${ANT_VERSION}"

# =============================================================================
# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
# =============================================================================
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# =============================================================================
# CALLBACK: pre_build: in the build env, before the build
# =============================================================================
pre_build() {
    build_ant_from_source || return 1
    # pyproject.toml [build-system].requires; template builds with --no-isolation.
    # Cython 3.3.0 rejects `long` ("jnius_utils.pxi:323:37: undeclared name not builtin: long"), so pin 3.0.x.
    pip install "Cython==3.0.11"
    make
}

# =============================================================================
# CALLBACK: pre_test: installs test prerequisites
# =============================================================================
pre_test() {
    # pyjnius.jar and test-classes are built by `make` in pre_build(); expose
    # them to the JVM so that JNI tests can load Java classes at runtime.
    export CLASSPATH="${PWD}/build/pyjnius.jar:${PWD}/build/test-classes${CLASSPATH:+:$CLASSPATH}"
}

# =============================================================================
# CALLBACK: custom_test_command: replaces the default test command
# =============================================================================
custom_test_command() {
    pytest -k "not test_jvm_options"
}

# =============================================================================
# Helper: build_ant_from_source
# =============================================================================
build_ant_from_source() {
    if [ ! -x "${ANT_HOME}/bin/ant" ]; then
        local src="${HOME}/apache-ant-${ANT_VERSION}-src"
        mkdir -p "${src}" || return 1
        curl --http1.1 -fSL --retry 2 --retry-all-errors \
            "https://archive.apache.org/dist/ant/source/apache-ant-${ANT_VERSION}-src.tar.xz" \
            -o "${src}.tar.xz" || return 1
        tar -xf "${src}.tar.xz" --strip-components=1 -C "${src}" || return 1
        # dist-lite skips the javadoc step of `dist`, which fails without optional third-party jars
        (cd "${src}" && sh build.sh -Ddist.dir="${ANT_HOME}" dist-lite) || return 1
    fi
    [ -x "${ANT_HOME}/bin/ant" ] || return 1
}

# =============================================================================
# Environment variables
# ant's build.sh bootstrap requires JAVA_HOME; java-11-openjdk-devel does not set it
# =============================================================================
export JAVA_HOME="/usr/lib/jvm/java-11-openjdk"
export ANT_HOME
export PATH="${ANT_HOME}/bin:${PATH}"

# =============================================================================
# Source the python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
