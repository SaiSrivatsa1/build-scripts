# graphite environment
# Sourced by downstream packages or artifact consumers

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export GRAPHITE_PREFIX="${SCRIPT_DIR}"
export PATH="${GRAPHITE_PREFIX}/bin:${PATH:-}"
export CFLAGS="-I${GRAPHITE_PREFIX}/include ${CFLAGS:-}"
export CXXFLAGS="-I${GRAPHITE_PREFIX}/include ${CXXFLAGS:-}"
export CPPFLAGS="-I${GRAPHITE_PREFIX}/include ${CPPFLAGS:-}"
export CPATH="${GRAPHITE_PREFIX}/include:${CPATH:-}"
export LIBRARY_PATH="${GRAPHITE_PREFIX}/lib:${GRAPHITE_PREFIX}/lib64:${LIBRARY_PATH:-}"
export LD_LIBRARY_PATH="${GRAPHITE_PREFIX}/lib:${GRAPHITE_PREFIX}/lib64:${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${GRAPHITE_PREFIX}/lib/pkgconfig:${GRAPHITE_PREFIX}/lib64/pkgconfig:${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${GRAPHITE_PREFIX}:${CMAKE_PREFIX_PATH:-}"
