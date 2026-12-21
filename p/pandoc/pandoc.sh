#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pandoc
# Version       : 2.14.0.3
# Source repo   : https://www.rpmfind.net/linux/RPM/epel/9/s390x/Packages/p/pandoc-2.14.0.3-17.el9.s390x.html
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
#     can proceed; custom_install() extracts the binary and builds the wheel
#     auditwheel sees no .so files and passes the py3-none-any wheel unchanged
#
# Notes:
#   - Pandoc has no Python source; the wheel wraps the EPEL9 s390x RPM binary
#   - pre_clone() downloads the RPM and initialises a git tree so the template
#   - libffi/libgmp/libm/libz are standard RHEL9 base packages; not bundled so
#   - rpm2cpio / cpio are required to extract the RPM contents
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# REQUIRED: Package metadata
PACKAGE_NAME="pandoc"
PACKAGE_VERSION="${1:-2.14.0.3}"
PACKAGE_URL="https://www.rpmfind.net/linux/RPM/epel/9/s390x/Packages/p/pandoc-2.14.0.3-17.el9.s390x.html"

# OPTIONAL: Build configuration
# The payload is pandoc's own binaries -- usr/bin/pandoc, usr/bin/hsmarkdown and
# its man page -- however EPEL compiled them, so it belongs in the shared
# artifact prefix like any other native package. Published, a consumer gets
# pandoc on PATH through BUILD_DEPS; unpublished, anything needing pandoc at
# build time has no way to reach it.
PROVIDES_ARTIFACT="pandoc"
ARTIFACT_VERSION="${PACKAGE_VERSION}"
# Archive-backed source: CLONE_DIR must be absolute so the template's cd lands
# correctly and ${PWD}/dist is resolvable from custom_install().
CLONE_DIR="/workspace/${PACKAGE_NAME:-pandoc}"
LICENSE_SPDX="GPL-2.0-or-later"

# REQUIRED: Dependencies
# rpm provides rpm2cpio; patchelf comes from python.sh's .venv-build pip install
RH_DEP_PKGS="cpio rpm"
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# CALLBACK: pre_clone: before the source is cloned
pre_clone() {
    local rpm_url="https://dl.fedoraproject.org/pub/epel/9/Everything/s390x/Packages/p/pandoc-${ARTIFACT_VERSION}-17.el9.s390x.rpm"
    local archive="${CLONE_DIR}.rpm"

    mkdir -p "${CLONE_DIR}"

    # Download only when the archive is absent or empty (idempotent across retries).
    if [[ ! -s "${archive}" ]]; then
        curl --http1.1 -fSL --retry 2 --retry-all-errors \
            "${rpm_url}" -o "${archive}" || return 1
    fi

    rpm2cpio "${archive}" | cpio -idmv -D "${CLONE_DIR}" || return 1

    # Initialise a minimal git repository so clone_repository() can
    # "git checkout ${PACKAGE_VERSION}" without error.
    if [[ ! -d "${CLONE_DIR}/.git" ]]; then
        git -C "${CLONE_DIR}" init -q
        git -C "${CLONE_DIR}" add -A
        git -C "${CLONE_DIR}" \
            -c user.email=build@localhost -c user.name=build \
            commit -q -m "pandoc ${PACKAGE_VERSION}"
        git -C "${CLONE_DIR}" tag "${PACKAGE_VERSION}"
    fi
}

# CALLBACK: custom_install: replaces the default install step
custom_install() {
    local staging="${PWD}/pandoc_staging"
    local moddir="${staging}/pandoc"

    rm -rf "${staging}"
    mkdir -p "${moddir}"

    # ---- copy the whole extracted RPM payload, not just the binary ----
    # The RPM also ships usr/bin/hsmarkdown and usr/share/man/man1/pandoc.1.gz;
    # taking only usr/bin/pandoc shipped less than EPEL's package contains.
    cp -a "${PWD}/usr/." "${moddir}/" || return 1

    # ---- Python wrapper ----
    # From __init__.py beside this script, the same way setup.py and MANIFEST.in
    # are taken below. It is real Python source: in a heredoc it was invisible to
    # every linter and formatter, and editing it meant editing a shell string.
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/__init__.py" \
        > "${moddir}/__init__.py" || return 1

    # ---- fetch upstream licence ----
    curl --http1.1 -fSL --retry 2 --retry-all-errors \
        "https://raw.githubusercontent.com/jgm/pandoc/${ARTIFACT_VERSION}/COPYRIGHT" \
        -o "${staging}/LICENSE" || return 1

    # ---- publish the payload as an artifact ----
    # Copied from the staged module, which already holds the whole extracted
    # tree, so the prefix and the wheel ship identical files. One cp -a, not a
    # file at a time: every interpreter's container publishes into this same
    # prefix, and a partially written bin/ is visible to a sibling mid-read.
    # _generate_env_sh puts ${prefix}/bin on PATH, which is what a consumer of
    # a command-line tool needs from BUILD_DEPS.
    local prefix
    prefix="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    mkdir -p "${prefix}" || return 1
    cp -a "${moddir}/." "${prefix}/" || return 1
    rm -f "${prefix}/__init__.py"
    cp "${staging}/LICENSE" "${prefix}/LICENSE" || return 1
    _generate_env_sh "${prefix}" "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}"
    generate_artifact_manifest "${prefix}" "${PROVIDES_ARTIFACT}" \
        "${ARTIFACT_VERSION}" "${PACKAGE_URL}" "${LICENSE_SPDX}"
    [[ -x "${prefix}/bin/pandoc" ]] || {
        log_error "pandoc binary not published at ${prefix}/bin/pandoc"
        return 1
    }

    # ---- substitute version placeholder and copy packaging files ----
    sed "s/@VERSION@/${ARTIFACT_VERSION}/" "${SCRIPT_DIR}/setup.py" \
        > "${staging}/setup.py"
    cp "${SCRIPT_DIR}/MANIFEST.in" "${staging}/MANIFEST.in"

    # ---- build the wheel ----
    # Step 9 of python.sh scans dist/*.whl from the checkout root (${PWD}) and
    # publishes it to ${OUTPUT_DIR} itself.
    mkdir -p "${PWD}/dist"
    (
        cd "${staging}"
        python -m build --no-isolation --wheel --outdir "${PWD}/../dist"
    ) || return 1
}

# CALLBACK: custom_test_command: replaces the default test command
custom_test_command() {
    which pandoc || return 1
    pandoc --version || return 1
}

# Source the python template to execute the build workflow
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
