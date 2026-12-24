#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : psycopg2
# Version       : 2.9.11
# Source repo   : https://github.com/psycopg/psycopg2.git
# Tested on     : UBI:9.8
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Sai-Sindhuri-Avulamanda <Sai.Sindhuri.Avulamanda@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
#     and the headers/libraries required at compile time
#     env vars; connection-free tests (errcodes, sql, ipaddress, errors) run
#     without a server
#
# Notes:
#   - C extension that links against libpq; postgresql-devel provides pg_config
#   - setup.py locates PostgreSQL via pg_config on PATH; no extra flags needed
#   - Tests that require a live PostgreSQL server read PSYCOPG2_TESTDB_* / PG*
#   - postgresql-server is not in any enabled UBI9 repo; built from source below
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="psycopg2"
PACKAGE_VERSION="${1:-2.9.11}"
PACKAGE_URL="https://github.com/psycopg/psycopg2.git"

# REQUIRED: Dependencies
# postgresql-devel: pg_config and libpq headers needed to compile the C extension
# readline-devel, zlib-devel, openssl-devel: required to build PostgreSQL from source
RH_DEP_PKGS="openssl-devel postgresql-devel readline-devel zlib-devel"

# OPTIONAL: Build configuration
# postgresql-server is not in any enabled UBI9/s390x repository.
# Build PostgreSQL 17.5 from source to obtain initdb, pg_ctl, createdb, pg_isready.
# Top-level exports so all hooks and custom_test_command() see them.
PG_BUILD_VERSION="17.5"
PG_PREFIX="${WORKSPACE:-/workspace}/.deps/pg17"
# Stable absolute socket dir: set here so PSYCOPG2_TESTDB_HOST (also top-level)
# and pre_test() both resolve to the same path regardless of PWD at eval time.
PG_SOCKET_DIR="${WORKSPACE:-/workspace}/.deps/pgsocket"
PG_DATA_DIR="${WORKSPACE:-/workspace}/.deps/pgdata"

# CALLBACK: post_clone: after the clone, worktree at PACKAGE_VERSION
post_clone() {
    if [[ -f "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch" ]]; then
        log_info "Applying generated patch..."
        git apply "${SCRIPT_DIR}/patches/${PACKAGE_NAME}.patch"
    fi
}

# CALLBACK: pre_build: in the build env, before the build
pre_build() {
    build_postgresql_from_source || return 1
}

# CALLBACK: pre_test: installs test prerequisites
pre_test() {
    local pgdata="${PG_DATA_DIR}"
    local pgsocket="${PG_SOCKET_DIR}"
    local pglog="${WORKSPACE:-/workspace}/.deps/pgserver.log"

    mkdir -p "${pgsocket}"

    # Initialize the cluster as the current user (no root needed)
    initdb -D "${pgdata}" --no-locale --encoding=UTF8

    # Start the server listening on the Unix socket only
    pg_ctl -D "${pgdata}" -l "${pglog}" \
        -o "-k '${pgsocket}' -h ''" \
        start

    # Wait up to 20 seconds for the server to become ready
    local i
    for i in $(seq 1 20); do
        if pg_isready -h "${pgsocket}" >/dev/null 2>&1; then
            echo "PostgreSQL is ready"
            break
        fi
        sleep 1
    done

    if ! pg_isready -h "${pgsocket}" >/dev/null 2>&1; then
        cat "${pglog}"
        return 1
    fi

    # Create the test database
    createdb -h "${pgsocket}" "${PSYCOPG2_TESTDB}"
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    pytest -v tests/
}

# CALLBACK: build_postgresql_from_source
build_postgresql_from_source() {
    local src
    src="$(mktemp -d)" || return 1
    curl --http1.1 -fSL --retry 5 --retry-all-errors \
        "https://ftp.postgresql.org/pub/source/v${PG_BUILD_VERSION}/postgresql-${PG_BUILD_VERSION}.tar.bz2" \
        | tar -xj -C "${src}" --strip-components=1 || return 1
    (
        cd "${src}" || exit 1
        ./configure --prefix="${PG_PREFIX}" \
            --without-icu \
            --without-ldap \
            --without-pam \
            --without-gssapi \
            --with-openssl \
            --without-readline \
            || exit 1
        make -j"$(nproc)" || exit 1
        make install || exit 1
    ) || return 1
    rm -rf "${src}"
}

export PATH="${PG_PREFIX}/bin:${PATH}"
export LD_LIBRARY_PATH="${PG_PREFIX}/lib:${LD_LIBRARY_PATH:-}"
# Test database connection settings; testconfig.py reads these env vars.
# Exported at the top level so they survive the pre_test() subshell boundary
# and are visible to custom_test_command() (which runs in the main shell).
export PSYCOPG2_TESTDB="psycopg2_test"
# Use the Unix-socket directory so no TCP port is needed.
# Must use the same stable absolute path as PG_SOCKET_DIR above — PWD is the
# build-scripts dir at top-level eval time, not the checkout root.
export PSYCOPG2_TESTDB_HOST="${PG_SOCKET_DIR}"
export PSYCOPG2_TESTDB_USER="$(id -un)"
export PSYCOPG2_TESTDB_PASSWORD=""
# No port needed for Unix-socket connections; leave unset so testconfig.py omits it
unset PSYCOPG2_TESTDB_PORT

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
