#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : future
# Version       : v1.0.0
# Source repo   : https://github.com/PythonCharmers/python-future
# Tested on     : Red Hat Enterprise Linux 9.8 (Plow)
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Aritrika Ghosh <aritrika@ibm.com>
#
# Disclaimer    : This script has been tested in root mode on given
# ==========      platform using the mentioned version of the package.
#                 It may not work as expected with newer versions of the
#                 package and/or distribution. In such case, please
#                 contact "Maintainer" of this script.
#
# Notes:
#   - future is a Python 2/3 compatibility library providing clean single-source
#     support for both Python versions via backports and forward-ported interfaces
#   - Published noarch wheel; installed directly from PyPI (no source rebuild)
#   - No compiled extensions; no extra system packages needed
#   - Test suite includes Windows-only urllib path tests (url2pathname /
#     pathname2url with drive letters and UNC paths) that are structurally
#     incompatible with POSIX/Linux — these are deselected, not failures
# -----------------------------------------------------------------------------

# Resolve the absolute path of this script's directory so the python.sh
# template can be sourced regardless of the caller's working directory.
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# PACKAGE_VERSION defaults to v1.0.0 and can be overridden by passing $1.
# =============================================================================
PACKAGE_NAME="future"
PACKAGE_VERSION="${1:-v1.0.0}"
PACKAGE_URL="https://github.com/PythonCharmers/python-future"

# =============================================================================
# OPTIONAL: Build configuration
# NOARCH=true tells the python template to skip a local source build and
# install the package directly from PyPI instead.  future ships a pure-Python
# noarch wheel so no architecture-specific compilation is required.
# =============================================================================
NOARCH="true"

# =============================================================================
# REQUIRED: System-level dependencies (Red Hat / dnf packages)
# future has no compiled extensions and requires no additional RPM packages
# beyond what is already present in the base container toolchain.
# =============================================================================
RH_DEP_PKGS=""

# =============================================================================
# OPTIONAL: custom_test_command hook
# Overrides the default pytest invocation used by the python template.
# --import-mode=importlib  ensures test modules are isolated and do not
#                          interfere with the installed package namespace.
# -o "addopts="            clears any addopts defined in pytest.ini so that
#                          the deselect flags below are not overridden.
#
# Deselected test classes (reason for each):
#
#   test_urllib2.py::HandlerTests::test_ftp
#   test_urllib2.py::test_main
#     Require a live FTP server; not available in the containerised CI
#     environment and would cause a network connection timeout.
#
#   test_urllib.py::URL2PathNameTests
#   test_urllib.py::PathName2URLTests
#   test_urllib_toplevel.py::URL2PathNameTests
#   test_urllib_toplevel.py::PathName2URLTests
#     These classes test Windows-specific path conversion semantics:
#     drive letters (C:\), UNC paths (\\\server\share), and the mapping
#     between them and file:// URLs (///C:, /////server/share).
#     On Linux the urllib backport delegates to the POSIX implementation
#     which has no concept of Windows drive letters or UNC notation, so
#     the assertions are structurally impossible to satisfy on this platform.
#     This is a known upstream limitation, not a regression in v1.0.0.
# =============================================================================
custom_test_command() {
    python -m pytest --import-mode=importlib -o "addopts=" \
        --deselect tests/test_future/test_urllib2.py::HandlerTests::test_ftp \
        --deselect tests/test_future/test_urllib2.py::test_main \
        --deselect tests/test_future/test_urllib.py::URL2PathNameTests \
        --deselect tests/test_future/test_urllib.py::PathName2URLTests \
        --deselect tests/test_future/test_urllib_toplevel.py::URL2PathNameTests \
        --deselect tests/test_future/test_urllib_toplevel.py::PathName2URLTests
}

# =============================================================================
# Source the python template to execute the full build workflow:
#   clone → (skip build if NOARCH) → create venv → install → test
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
