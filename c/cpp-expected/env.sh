# cpp-expected environment
# Sourced by downstream packages or artifact consumers

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export CPP_EXPECTED_PREFIX="${SCRIPT_DIR}"
export CFLAGS="-I${CPP_EXPECTED_PREFIX}/include ${CFLAGS:-}"
export CXXFLAGS="-I${CPP_EXPECTED_PREFIX}/include ${CXXFLAGS:-}"
export CPPFLAGS="-I${CPP_EXPECTED_PREFIX}/include ${CPPFLAGS:-}"
export CPATH="${CPP_EXPECTED_PREFIX}/include:${CPATH:-}"
export CMAKE_PREFIX_PATH="${CPP_EXPECTED_PREFIX}:${CMAKE_PREFIX_PATH:-}"
