#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : wcwidth
# Version       : 0.2.13
# Source repo   : https://github.com/jquast/wcwidth.git
# Tested on     : RHEL:9.8 (s390x); Python 3.10-3.14
# Language      : Python
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Installs the assigned NOARCH release from PyPI through the Python template.
#   - Replaces the deprecated codecs.open fixture reader for Python 3.14.
#   - Preserves untranslated newlines, original fixtures and upstream test assertions.
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

PACKAGE_NAME="wcwidth"
PACKAGE_VERSION="${1:-0.2.13}"
PACKAGE_URL="https://github.com/jquast/wcwidth.git"
PYPI_NAME="wcwidth"
PYPI_VERSION="${PACKAGE_VERSION#v}"

NOARCH="true"
RH_DEP_PKGS=""
DEB_DEP_PKGS=""
SLES_DEP_PKGS=""

# Python 3.14 deprecates codecs.open. Preserve untranslated newlines while
# keeping the upstream emoji fixtures and strict warning policy intact.
pre_test() {
    python3 - <<'PY'
from pathlib import Path

path = Path("tests/test_emojis.py")
old = "codecs.open(os.path.join(os.path.dirname(__file__), filename), 'r', encoding='utf-8')"
new = "open(os.path.join(os.path.dirname(__file__), filename), 'r', encoding='utf-8', newline='')"
source = path.read_text()
if source.count(old) != 1:
    raise RuntimeError("Expected exactly one wcwidth emoji fixture reader")
path.write_text(source.replace(old, new))
PY
}

source "${SCRIPT_DIR}/../../v2-templates/python.sh"
