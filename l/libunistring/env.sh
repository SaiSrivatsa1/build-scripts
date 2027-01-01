# Source this file from the installed artifact directory.
_artifact_prefix="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_artifact_lib="${_artifact_prefix}/lib"
if [[ ! -d "${_artifact_lib}" && -d "${_artifact_prefix}/lib64" ]]; then
    _artifact_lib="${_artifact_prefix}/lib64"
fi
export LIBUNISTRING_PREFIX="${_artifact_prefix}"
export LIBUNISTRING_ROOT="${_artifact_prefix}"
export LIBUNISTRING_INCLUDE_DIR="${_artifact_prefix}/include"
export LIBUNISTRING_LIBRARY_DIR="${_artifact_lib}"
export LD_LIBRARY_PATH="${_artifact_lib}:${LD_LIBRARY_PATH:-}"
export LIBRARY_PATH="${_artifact_lib}:${LIBRARY_PATH:-}"
export CPATH="${_artifact_prefix}/include:${CPATH:-}"
export C_INCLUDE_PATH="${_artifact_prefix}/include:${C_INCLUDE_PATH:-}"
unset _artifact_prefix _artifact_lib
