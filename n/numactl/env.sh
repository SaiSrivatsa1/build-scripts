# numactl environment
# Sourced by downstream packages or artifact consumers

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export NUMACTL_PREFIX="${SCRIPT_DIR}"
export CFLAGS="-I${NUMACTL_PREFIX}/include ${CFLAGS:-}"
export CXXFLAGS="-I${NUMACTL_PREFIX}/include ${CXXFLAGS:-}"
export CPPFLAGS="-I${NUMACTL_PREFIX}/include ${CPPFLAGS:-}"
export CPATH="${NUMACTL_PREFIX}/include:${CPATH:-}"
export LIBRARY_PATH="${NUMACTL_PREFIX}/lib:${LIBRARY_PATH:-}"
export LD_LIBRARY_PATH="${NUMACTL_PREFIX}/lib:${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${NUMACTL_PREFIX}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${NUMACTL_PREFIX}:${CMAKE_PREFIX_PATH:-}"
export PATH="${NUMACTL_PREFIX}/bin:${PATH:-}"