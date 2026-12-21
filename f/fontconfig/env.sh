# Source this file from the installed artifact directory.
_artifact_prefix="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
_artifact_lib="${_artifact_prefix}/lib"
if [[ ! -d "${_artifact_lib}" && -d "${_artifact_prefix}/lib64" ]]; then
    _artifact_lib="${_artifact_prefix}/lib64"
fi
export FONTCONFIG_PREFIX="${_artifact_prefix}"
export FONTCONFIG_INCLUDE_DIR="${_artifact_prefix}/include"
export FONTCONFIG_LIBRARY_DIR="${_artifact_lib}"
export FONTCONFIG_PATH="${_artifact_prefix}/etc/fonts"
export FONTCONFIG_FILE="${_artifact_prefix}/etc/fonts/fonts.conf"
export PATH="${_artifact_prefix}/bin:${PATH}"
export LD_LIBRARY_PATH="${_artifact_lib}:${LD_LIBRARY_PATH:-}"
export LIBRARY_PATH="${_artifact_lib}:${LIBRARY_PATH:-}"
export CPATH="${_artifact_prefix}/include:${CPATH:-}"
export PKG_CONFIG_PATH="${_artifact_lib}/pkgconfig:${PKG_CONFIG_PATH:-}"
export CMAKE_PREFIX_PATH="${_artifact_prefix}:${CMAKE_PREFIX_PATH:-}"
unset _artifact_prefix _artifact_lib
