# freetype environment
# Sourced by downstream packages or artifact consumers

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export FREETYPE_PREFIX="${SCRIPT_DIR}"
export PATH="${FREETYPE_PREFIX}/bin:${PATH:-}"
export CFLAGS="-I${FREETYPE_PREFIX}/include -I${FREETYPE_PREFIX}/include/freetype2 ${CFLAGS:-}"
export CXXFLAGS="-I${FREETYPE_PREFIX}/include -I${FREETYPE_PREFIX}/include/freetype2 ${CXXFLAGS:-}"
export CPPFLAGS="-I${FREETYPE_PREFIX}/include -I${FREETYPE_PREFIX}/include/freetype2 ${CPPFLAGS:-}"
export CPATH="${FREETYPE_PREFIX}/include:${FREETYPE_PREFIX}/include/freetype2:${CPATH:-}"
export LIBRARY_PATH="${FREETYPE_PREFIX}/lib:${FREETYPE_PREFIX}/lib64:${LIBRARY_PATH:-}"
export LD_LIBRARY_PATH="${FREETYPE_PREFIX}/lib:${FREETYPE_PREFIX}/lib64:${LD_LIBRARY_PATH:-}"
export PKG_CONFIG_PATH="${FREETYPE_PREFIX}/lib/pkgconfig:${FREETYPE_PREFIX}/lib64/pkgconfig:${PKG_CONFIG_PATH:-}"
