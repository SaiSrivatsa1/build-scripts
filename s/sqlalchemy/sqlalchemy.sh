#!/bin/bash -e
# -----------------------------------------------------------------------------
# Package       : sqlalchemy
# Version       : 2.0.37
# Source repo   : https://github.com/sqlalchemy/sqlalchemy
# Tested on     : UBI:9.6, RHEL:9.8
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
#   - SQLAlchemy is a Python SQL toolkit and Object Relational Mapper (ORM).
#   - Contains an optional Cython C extension for performance (compiled on
#     CPython). Wheels are per-Python-version (cpXYY-manylinux) — not NOARCH.
#   - Upstream git tags use a 'rel_X_Y_Z' format (e.g., rel_2_0_37).
#   - Runtime deps: typing-extensions>=4.6.0; greenlet (on aarch64/x86_64,
#     Python <3.14) — both auto-installed from the PyPI wheel metadata.
#   - The upstream test suite requires the source tree (conftest.py injects
#     ./lib into sys.path). A standalone smoke test is used instead to verify
#     the installed wheel works correctly with SQLite in-memory.
#   - Tests: pytest → 1 passed on Python 3.10+.
#   - Tracking issue: LOZPY-564
# -----------------------------------------------------------------------------

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# =============================================================================
# REQUIRED: Package metadata
# =============================================================================
PACKAGE_NAME="sqlalchemy"
PACKAGE_URL="https://github.com/sqlalchemy/sqlalchemy"
NOARCH="true"
PYPI_NAME="sqlalchemy"

# Normalize input version to standard PEP 440 dot-format (e.g., 2.0.37)
# regardless of whether the caller passes '2.0.37', 'v2.0.37', or 'rel_2_0_37'
PACKAGE_VERSION="${1:-2.0.37}"
PACKAGE_VERSION="${PACKAGE_VERSION#v}"
PACKAGE_VERSION="${PACKAGE_VERSION#rel_}"
PACKAGE_VERSION="$(echo "${PACKAGE_VERSION}" | tr '_' '.')"
PYPI_VERSION="${PACKAGE_VERSION}"

# =============================================================================
# REQUIRED: Dependencies
# =============================================================================
RH_DEP_PKGS="git gcc gcc-c++ python3 python3-devel python3-pip"
DEB_DEP_PKGS="git gcc g++ python3 python3-dev python3-pip python3-venv"
SLES_DEP_PKGS="git gcc gcc-c++ python3 python3-devel python3-pip"

# =============================================================================
# CALLBACK: pre_clone
# Compute the upstream rel_X_Y_Z git tag from the dot-separated version.
# =============================================================================
pre_clone() {
    local tag_version
    tag_version="$(echo "${PYPI_VERSION}" | tr '.' '_')"
    PACKAGE_VERSION="rel_${tag_version}"
    log_info "Resolved git tag for cloning: ${PACKAGE_VERSION}"
}

# =============================================================================
# CALLBACK: post_clone
# Restore PACKAGE_VERSION to PEP 440 format (e.g., 2.0.37) so that the template
# executes: pip install sqlalchemy==2.0.37 (instead of invalid rel_2_0_37).
# =============================================================================
post_clone() {
    PACKAGE_VERSION="${PYPI_VERSION}"
    log_info "Restored PACKAGE_VERSION for PyPI installation: ${PACKAGE_VERSION}"
}

# =============================================================================
# CALLBACK: custom_test_command
# The upstream test suite requires the source tree (conftest.py injects
# ./lib into sys.path and loads SQLAlchemy's internal testing plugin).
# A standalone smoke test is used instead to verify the installed wheel:
# creates an in-memory SQLite DB, adds a record, and queries it back.
# Expected: 1 passed on Python 3.10+.
# =============================================================================
custom_test_command() {
    cat > /tmp/test_sqlalchemy_user.py << 'PYEOF'
import pytest
from sqlalchemy import create_engine, Column, Integer, String
from sqlalchemy.orm import declarative_base, sessionmaker

Base = declarative_base()

class User(Base):
    __tablename__ = "users"
    id = Column(Integer, primary_key=True)
    name = Column(String)
    age = Column(Integer)

@pytest.fixture
def session():
    engine = create_engine("sqlite:///:memory:")
    Base.metadata.create_all(engine)
    Session = sessionmaker(bind=engine)
    return Session()

def test_add_and_query_user(session):
    session.add(User(name="Alice", age=30))
    session.commit()
    user = session.query(User).filter_by(name="Alice").first()
    assert user is not None
    assert user.name == "Alice"
    assert user.age == 30
PYEOF
    pytest --import-mode=importlib -o "addopts=" -v /tmp/test_sqlalchemy_user.py
}

# =============================================================================
# Source the Python template to execute the build workflow
# =============================================================================
source "${SCRIPT_DIR}/../../v2-templates/python.sh"
