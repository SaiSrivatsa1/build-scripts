#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : pkginfo
# Version       : 1.12.1.1
# Source repo   : https://pypi.org/project/pkginfo
# Tested on     : UBI:9.6
# Language      : Python
# Ci-Check      : True
# Script License: Apache License, Version 2 or later
# Maintainer    : Build Scripts Team <build-scripts@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - pkginfo is a pure Python library (PyPI: pkginfo) to query metadata from
#     sdist/bdists/installed packages.
#   - Pure Python wheel (py3-none-any) — NOARCH=true, installed from PyPI.
#   - Upstream source was hosted on Launchpad (Bazaar VCS), which is not
#     git-cloneable. pre_clone() fetches the sdist from PyPI and creates a
#     local git repo so the standard clone_repository flow works unmodified.
#   - Upstream version tags have no 'v' prefix (e.g., 1.12.1.1).
#   - Test deps: pytest (included in the sdist under pkginfo/tests/).
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="pkginfo"
PACKAGE_URL="https://pypi.org/project/pkginfo"
NOARCH="true"

PACKAGE_VERSION="${1:-1.12.1.1}"
PACKAGE_VERSION="${PACKAGE_VERSION#v}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git python3 python3-devel python3-pip"
DEB_DEP_PKGS="git python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_clone
# The upstream Launchpad repository uses Bazaar (not git) and is not
# git-cloneable. Download the sdist from PyPI, extract it into $CLONE_DIR,
# and create a minimal git repo tagged with $PACKAGE_VERSION so that
# clone_repository finds the directory already populated and the subsequent
# git checkout succeeds without hitting the network for the dead Launchpad URL.
# =============================================================================
pre_clone() {
    local sdist_url="https://files.pythonhosted.org/packages/source/p/pkginfo/pkginfo-${PACKAGE_VERSION}.tar.gz"
    local sdist_archive="pkginfo-${PACKAGE_VERSION}.tar.gz"

    log_info "Downloading pkginfo sdist from PyPI: ${sdist_url}"
    if ! curl -fsSL "${sdist_url}" -o "${sdist_archive}"; then
        log_error "Failed to download pkginfo sdist for version ${PACKAGE_VERSION}"
        report_clone_fail
    fi

    log_info "Extracting sdist..."
    if ! tar -xzf "${sdist_archive}"; then
        log_error "Failed to extract pkginfo sdist"
        report_clone_fail
    fi

    # Rename the extracted directory to $CLONE_DIR (pkginfo-1.12.1.1 -> pkginfo)
    if [[ -d "pkginfo-${PACKAGE_VERSION}" && ! -d "${CLONE_DIR}" ]]; then
        mv "pkginfo-${PACKAGE_VERSION}" "${CLONE_DIR}"
    fi

    # Create a minimal git repo so clone_repository can checkout the tag
    (
        cd "${CLONE_DIR}"
        git init -q
        git config user.email "build@ibm.com"
        git config user.name "Build Scripts"
        git add -A
        git commit -q -m "pkginfo ${PACKAGE_VERSION}"
        git tag "${PACKAGE_VERSION}"
    )

    rm -f "${sdist_archive}"
    log_info "pkginfo source tree prepared at ${CLONE_DIR} (tag: ${PACKAGE_VERSION})"
}

# =============================================================================
# CALLBACK: custom_test_command
# Installs pytest and runs the upstream test suite from the cloned sdist tree.
# =============================================================================
custom_test_command() {
    log_info "Running pkginfo test suite..."
    pytest pkginfo/tests/ -v
    log_info "pkginfo test suite completed."
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
