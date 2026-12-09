#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 vxperson and mohamadaltailouny-ux
# Build the KrystalOS KWin effect from source into a Qt plugin directory.
set -euo pipefail

krystalos_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
effect_src="${krystalos_root}/kwin/krystalos-bottom-corners"
output_root="${KRYSTALOS_KWIN_EFFECT_PREFIX:-${krystalos_root}/build/kwin-effect}"
build_dir="${KRYSTALOS_KWIN_EFFECT_BUILD_DIR:-${krystalos_root}/build/kwin-effect-build}"

if [[ ! -f "${effect_src}/CMakeLists.txt" ]]; then
    printf 'ERROR: KWin effect source not found: %s\n' "${effect_src}" >&2
    exit 1
fi

cmake -S "${effect_src}" -B "${build_dir}" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX="${output_root}"
cmake --build "${build_dir}"
cmake --install "${build_dir}"

plugin="${output_root}/lib/qt6/plugins/kwin/effects/plugins/libkrystalosbottomcorners.so"
[[ -f "${plugin}" ]] || {
    printf 'ERROR: effect plugin was not installed: %s\n' "${plugin}" >&2
    exit 1
}

printf 'Built KrystalOS KWin effect: %s\n' "${plugin}"
printf 'Set KRYSTALOS_KWIN_EFFECT_DIR=%s before starting a session.\n' \
    "${output_root}/lib/qt6/plugins"
