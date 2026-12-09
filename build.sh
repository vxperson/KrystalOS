#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 vxperson and mohamadaltailouny-ux
# Build the KrystalOS live ISO with mkarchiso.
set -euo pipefail

repo_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
profile_src="${repo_dir}/profiles/krystalos"
work_dir="${KRYSTALOS_WORK_DIR:-${repo_dir}/build/work}"
out_dir="${KRYSTALOS_OUT_DIR:-${repo_dir}/build/out}"
local_packages="${profile_src}/packages.local"

# mkarchiso needs root. Use sudo when invoked as a normal user.
sudo_cmd=()
if (( EUID != 0 )); then
    sudo_cmd=(sudo)
fi

usage() {
    cat <<EOF
Usage: $(basename "$0") [build|clean]

  build  Build the ISO into ${out_dir} (default)
  clean  Remove all generated files under ${repo_dir}/build

Optional extras:
  - Add packages to profiles/krystalos/packages.x86_64, or list them
    one-per-line in profiles/krystalos/packages.local (merged at build time,
    useful for local/experimental packages).
  - Set SOURCE_DATE_EPOCH for reproducible builds.
  - Override KRYSTALOS_WORK_DIR / KRYSTALOS_OUT_DIR to move build artifacts.
EOF
}

case "${1:-build}" in
    build) ;;
    clean)
        "${sudo_cmd[@]}" rm -rf -- "${repo_dir}/build"
        echo "Removed ${repo_dir}/build"
        exit 0
        ;;
    -h|--help|help)
        usage
        exit 0
        ;;
    *)
        usage >&2
        exit 1
        ;;
esac

if ! command -v mkarchiso &>/dev/null; then
    echo "ERROR: mkarchiso not found. Install it with: sudo pacman -S archiso" >&2
    exit 1
fi

profile="${profile_src}"
if [[ -f "${local_packages}" ]]; then
    profile="${repo_dir}/build/profile"
    rm -rf -- "${profile}"
    mkdir -p -- "$(dirname -- "${profile}")"
    cp -a -- "${profile_src}" "${profile}"
    [[ -s "${local_packages}" ]] && cat -- "${local_packages}" >>"${profile}/packages.x86_64"
    echo "==> Merging packages.local into the profile"
fi

mkdir -p -- "${work_dir}" "${out_dir}"

echo "==> Profile: ${profile}"
echo "==> Work:    ${work_dir}"
echo "==> Output:  ${out_dir}"

"${sudo_cmd[@]}" env \
    SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-$(date +%s)}" \
    mkarchiso -v -w "${work_dir}" -o "${out_dir}" "${profile}"

# mkarchiso runs as root; hand the finished ISO back to the caller.
"${sudo_cmd[@]}" chown -R -- "$(id -u):$(id -g)" "${out_dir}"

echo "==> Finished. ISOs are in ${out_dir}"
ls -lh -- "${out_dir}"/*.iso
