# Source this file from the installed artifact directory.
_artifact_prefix="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export FMT_PREFIX="${_artifact_prefix}"
export FMT_INCLUDE_DIR="${_artifact_prefix}/include"
export FMT_LIBRARY_DIR="${_artifact_prefix}/lib"
export LD_LIBRARY_PATH="${_artifact_prefix}/lib:${LD_LIBRARY_PATH:-}"
export LIBRARY_PATH="${_artifact_prefix}/lib:${LIBRARY_PATH:-}"
export CPATH="${_artifact_prefix}/include:${CPATH:-}"
export PKG_CONFIG_PATH="${_artifact_prefix}/lib/pkgconfig:${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${_artifact_prefix}:${CMAKE_PREFIX_PATH:-}"
unset _artifact_prefix
