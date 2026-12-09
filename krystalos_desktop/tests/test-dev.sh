#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 vxperson and mohamadaltailouny-ux
# Exercise the dev launcher's config resolution without starting a shell.
set -euo pipefail

krystalos_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
dev_bin="${krystalos_root}/bin/krystalos-dev"
tmpdir="$(mktemp -d)"
trap 'rm -rf -- "${tmpdir}"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

mkdir -p "${tmpdir}/fakebin" "${tmpdir}/config/quickshell/krystalos-light"
touch "${tmpdir}/config/quickshell/krystalos-light/shell.qml"
cat >"${tmpdir}/fakebin/qs" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\${KRYSTALOS_MODE:-}" >"${tmpdir}/mode"
printf '%s\n' "\$@" >"${tmpdir}/args"
EOF
chmod +x "${tmpdir}/fakebin/qs"

export PATH="${tmpdir}/fakebin:${PATH}"
export KRYSTALOS_CONFIG_DIR="${tmpdir}/config"

"${dev_bin}" shell light >/dev/null
[[ "$(cat "${tmpdir}/mode")" == "light" ]] || fail "KRYSTALOS_MODE was not exported"
[[ "$(sed -n '1p' "${tmpdir}/args")" == "-n" ]] || fail "missing -n flag"
[[ "$(sed -n '2p' "${tmpdir}/args")" == "-p" ]] || fail "dev launcher did not use --path"
[[ "$(sed -n '3p' "${tmpdir}/args")" == \
    "${tmpdir}/config/quickshell/krystalos-light/shell.qml" ]] || fail "wrong QML path"

if "${dev_bin}" shell bogus >/dev/null 2>&1; then
    fail "invalid mode was accepted"
fi

rm "${tmpdir}/config/quickshell/krystalos-light/shell.qml"
if "${dev_bin}" shell light >/dev/null 2>&1; then
    fail "missing config was accepted"
fi

printf 'krystalos-dev: all tests passed\n'
