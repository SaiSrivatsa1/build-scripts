#!/bin/bash
# -----------------------------------------------------------------------------
# Package       : lcms2
# Version       : 2.12
# Source repo   : https://github.com/mm2/Little-CMS
# Tested on     : RHEL:9.8 (s390x), Python 3.10-3.14
# Language      : C
# Script License: Apache License, Version 2 or later
# Maintainer    : Niyam Siwach <niyam@ibm.com>
#
# Notes:
#   - Package-local helper for staging and building the native payload wheel.
#   - Uses the package setup.py, pyproject.toml and __init__.py files.
#   - Called by the main package recipe; preserves native libraries and headers.
#   - The recorded test environment is shared with the main package recipe.
# -----------------------------------------------------------------------------

_build_native_payload_wheel() (
    set -e
    unset PYTHONPATH PYTHONHOME
    local work artifact output python_bin module version wheel
    [[ "$(uname -s)" == Linux ]] || { log_error "Native payload wheels require Linux"; return 1; }
    artifact="$(artifact_dir "${PROVIDES_ARTIFACT}" "${ARTIFACT_VERSION}")"
    artifact="$(cd "${artifact}" && pwd)" || return 1
    output="${OUTPUT_DIR}"
    mkdir -p "${output}/artifacts" "${SOURCE_DIR}/dist" || return 1
    output="$(cd "${output}" && pwd)" || return 1
    work="$(mktemp -d)" || return 1
    trap 'rm -rf "${work}"' EXIT
    python_bin="${NATIVE_WHEEL_PYTHON:-python3}"
    "${python_bin}" -m venv "${work}/build-venv" || return 1
    source "${work}/build-venv/bin/activate" || return 1
    python -m pip install 'setuptools>=68,<81' 'wheel>=0.41,<0.46' 'build>=1,<2' 'packaging>=23' || return 1
    module="${NATIVE_WHEEL_MODULE:-${PACKAGE_NAME//-/_}}"
    module="${module//./_}"
    version="$(python "${SCRIPT_DIR}/setup.py" version \
        "${NATIVE_WHEEL_VERSION:-${ARTIFACT_VERSION}}")" || return 1
    export NATIVE_WHEEL_MODULE="${module}" NATIVE_WHEEL_VERSION="${version}"
    local license_args=() license_file
    for license_file in ${NATIVE_WHEEL_LICENSE_FILES:-}; do
        license_args+=(--license-file "${license_file}")
    done
    python "${SCRIPT_DIR}/setup.py" stage \
        --artifact "${artifact}" --source "${SOURCE_DIR}" --package-dir "${SCRIPT_DIR}" \
        --project "${work}/project" --module "${module}" "${license_args[@]}" || return 1
    (cd "${work}/project" && python -m build --wheel --no-isolation) || return 1
    local wheels=("${work}/project/dist/"*.whl)
    [[ ${#wheels[@]} -eq 1 && -f "${wheels[0]}" ]] || return 1
    wheel="${wheels[0]}"
    # Install only our wheel, in a separate venv, outside both source trees.
    "${python_bin}" -m venv "${work}/test-venv" || return 1
    "${work}/test-venv/bin/python" -m pip install --no-index --no-deps "${wheel}" || return 1
    (cd "${work}" && "${work}/test-venv/bin/python" -I "${SCRIPT_DIR}/setup.py" verify \
        --wheel "${wheel}" --project "${work}/project" --module "${module}" \
        --distribution "${PACKAGE_NAME}" --version "${version}" \
        --receipt "${output}/native-wheel-evidence.json") || return 1
    cp "${wheel}" "${SOURCE_DIR}/dist/" || return 1
    cp "${wheel}" "${output}/" || return 1
    ln -f "${output}/$(basename "${wheel}")" "${output}/artifacts/" 2>/dev/null || \
        cp "${wheel}" "${output}/artifacts/" || return 1
    log_info "Native payload wheel built and installation verified: ${output}/artifacts/$(basename "${wheel}")"
)
