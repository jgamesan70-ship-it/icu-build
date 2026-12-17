#!/usr/bin/env bash

set -euo pipefail

readonly ICU_VERSION="75.1"
readonly ICU_TAG="release-75-1"
readonly ICU_REPOSITORY="https://github.com/unicode-org/icu.git"
readonly PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly ICU_SOURCE="${PROJECT_ROOT}/third_party/icu"

usage() {
    cat <<'USAGE'
Usage: build-icu.sh <LAX|AL6|M64>
       build-icu.sh --in-container <LAX|AL6>
       build-icu.sh --help

Download ICU 75.1 if needed and build/install ICU4C for one target.
LAX and AL6 run in Docker; M64 runs natively on macOS.
USAGE
}

fail() {
    printf 'Error: %s\n' "$*" >&2
    exit 1
}

download_icu() {
    if [[ -d "${ICU_SOURCE}" ]]; then
        local checked_out_tag
        checked_out_tag="$(git -C "${ICU_SOURCE}" describe --tags --exact-match HEAD 2>/dev/null)" ||
            fail "${ICU_SOURCE} exists but is not checked out at ${ICU_TAG}; remove it or check out the expected tag."
        [[ "${checked_out_tag}" == "${ICU_TAG}" ]] ||
            fail "${ICU_SOURCE} is at ${checked_out_tag}, expected ${ICU_TAG}."
        return
    fi

    mkdir -p "${PROJECT_ROOT}/third_party"
    git clone --depth 1 --branch "${ICU_TAG}" "${ICU_REPOSITORY}" "${ICU_SOURCE}"
}

build_native() {
    local target="$1"
    local platform="$2"
    local cc="$3"
    local cxx="$4"
    local install_prefix="${PROJECT_ROOT}/build/install/${target}"
    local source_dir="${ICU_SOURCE}/icu4c/source"

    [[ -x "${source_dir}/runConfigureICU" ]] ||
        fail "ICU configure script not found under ${source_dir}."
    mkdir -p "${install_prefix}"

    printf 'Building ICU %s for %s (platform: %s, CC: %s, CXX: %s)\n' \
        "${ICU_VERSION}" "${target}" "${platform}" "${cc}" "${cxx}"
    (
        cd "${source_dir}"
        env CC="${cc}" CXX="${cxx}" ./runConfigureICU "${platform}" \
            "--prefix=${install_prefix}"
        make -j"${JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 2)}"
        make install
    )
}

run_container_build() {
    local target="$1"
    local image platform

    case "${target}" in
        LAX)
            image="${LAX_IMAGE:-}"
            platform="${LAX_PLATFORM:-linux/amd64}"
            [[ -n "${image}" ]] || fail "Set LAX_IMAGE to a Linux/Intel compiler build image."
            ;;
        AL6)
            image="${AL6_IMAGE:-}"
            platform="${AL6_PLATFORM:-linux/arm64}"
            [[ -n "${image}" ]] || fail "Set AL6_IMAGE to a Linux ARM64/GCC build image."
            ;;
        *)
            fail "Docker builds are supported only for LAX and AL6."
            ;;
    esac

    command -v docker >/dev/null 2>&1 || fail "Docker is required for ${target}."
    docker run --rm \
        --platform "${platform}" \
        --volume "${PROJECT_ROOT}:/work" \
        --workdir /work \
        --env "JOBS=${JOBS:-}" \
        --env "LAX_CC=${LAX_CC:-icx}" \
        --env "LAX_CXX=${LAX_CXX:-icpx}" \
        --env "AL6_CC=${AL6_CC:-gcc}" \
        --env "AL6_CXX=${AL6_CXX:-g++}" \
        "${image}" \
        bash /work/scripts/build-icu.sh --in-container "${target}"
}

if [[ "${1:-}" == "--help" || "${1:-}" == "-h" ]]; then
    usage
    exit 0
fi

in_container=false
if [[ "${1:-}" == "--in-container" ]]; then
    in_container=true
    shift
fi

[[ "$#" -eq 1 ]] || {
    usage >&2
    exit 2
}

target="$1"
case "${target}" in
    LAX|AL6|M64) ;;
    *) fail "Unknown target '${target}'. Choose LAX, AL6, or M64." ;;
esac

if [[ "${in_container}" == true ]]; then
    case "${target}" in
        LAX)
            build_native "${target}" Linux "${LAX_CC:-icx}" "${LAX_CXX:-icpx}"
            ;;
        AL6)
            build_native "${target}" Linux "${AL6_CC:-gcc}" "${AL6_CXX:-g++}"
            ;;
        *)
            fail "M64 is a native macOS build and cannot run in a build container."
            ;;
    esac
    exit 0
fi

case "${target}" in
    LAX)
        [[ -n "${LAX_IMAGE:-}" ]] || fail "Set LAX_IMAGE to a Linux/Intel compiler build image."
        command -v docker >/dev/null 2>&1 || fail "Docker is required for LAX."
        ;;
    AL6)
        [[ -n "${AL6_IMAGE:-}" ]] || fail "Set AL6_IMAGE to a Linux ARM64/GCC build image."
        command -v docker >/dev/null 2>&1 || fail "Docker is required for AL6."
        ;;
    M64)
        [[ "$(uname -s)" == "Darwin" ]] ||
            fail "M64 must be built natively on macOS."
        ;;
esac

download_icu

case "${target}" in
    LAX|AL6)
        run_container_build "${target}"
        ;;
    M64)
        build_native "${target}" MacOSX "${M64_CC:-clang}" "${M64_CXX:-clang++}"
        ;;
esac
