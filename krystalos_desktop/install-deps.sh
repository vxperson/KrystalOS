#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 vxperson and mohamadaltailouny-ux
# Install the packages listed in packages.x86_64 on an Arch system.
set -euo pipefail

krystalos_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
manifest="${1:-${krystalos_root}/packages.x86_64}"

if [[ ! -f "${manifest}" ]]; then
    printf 'ERROR: package manifest not found: %s\n' "${manifest}" >&2
    exit 1
fi

# Same stripping mkarchiso uses: drop comment lines, strip inline comments,
# drop blank lines, and trim surrounding whitespace.
mapfile -t pkgs < <(
    sed -E '/^[[:blank:]]*#.*/d; s/#.*//; /^[[:blank:]]*$/d;
            s/^[[:blank:]]+//; s/[[:blank:]]+$//' "${manifest}"
)

if (( ${#pkgs[@]} == 0 )); then
    printf 'ERROR: no packages found in %s\n' "${manifest}" >&2
    exit 1
fi

sudo_cmd=()
if (( EUID != 0 )); then
    sudo_cmd=(sudo)
fi

printf '==> Installing %d packages from %s\n' "${#pkgs[@]}" "${manifest}"
"${sudo_cmd[@]}" pacman -S --needed "${pkgs[@]}"
