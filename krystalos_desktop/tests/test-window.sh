#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 vxperson and mohamadaltailouny-ux
# Exercise the window action helper in both modes with fake compositor tools.
set -euo pipefail

krystalos_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmpdir="$(mktemp -d)"
trap 'rm -rf -- "${tmpdir}"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

mkdir -p "${tmpdir}/fakebin" "${tmpdir}/runtime"
chmod 700 "${tmpdir}/runtime"
export XDG_RUNTIME_DIR="${tmpdir}/runtime"
export PATH="${tmpdir}/fakebin:${PATH}"

# The bridge is plain JavaScript without Node-specific globals.
if command -v node >/dev/null 2>&1; then
    node --check "${krystalos_root}/config/kwin/krystalos-window-bridge.js" \
        || fail "KWin bridge is not valid JavaScript"
fi

cat >"${tmpdir}/fakebin/swaymsg" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >>"${tmpdir}/sway-calls"
EOF
cat >"${tmpdir}/fakebin/qdbus6" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >>"${tmpdir}/qdbus-calls"
case "\$*" in
    *loadScript*)
        printf '9\n'
        printf '\n--- script ---\n' >>"${tmpdir}/kwin-scripts"
        for arg in "\$@"; do
            case "\$arg" in
                *.js) cat -- "\$arg" >>"${tmpdir}/kwin-scripts" ;;
            esac
        done
        ;;
    *) printf 'ok\n' ;;
esac
EOF
chmod +x "${tmpdir}/fakebin/"*
touch "${tmpdir}/runtime/sway-ipc.test.sock"

helper="${krystalos_root}/bin/krystalos-window-action"

# Light Mode uses swaymsg with a con_id selector.
KRYSTALOS_MODE=light "${helper}" close 42
KRYSTALOS_MODE=light "${helper}" minimize 42
KRYSTALOS_MODE=light "${helper}" restore 42
KRYSTALOS_MODE=light "${helper}" maximize 42
KRYSTALOS_MODE=light "${helper}" activate 42
for expected in "kill" "move scratchpad" "scratchpad show" "fullscreen toggle" "focus"; do
    grep -qF -- "[con_id=42] ${expected}" "${tmpdir}/sway-calls" \
        || fail "sway action '${expected}' was not sent"
done
[[ ! -s "${tmpdir}/qdbus-calls" ]] || fail "light mode unexpectedly used KWin D-Bus"

# Normal Mode generates a short KWin script, runs it and unloads it again.
KRYSTALOS_MODE=normal "${helper}" close '{abc-123}'
KRYSTALOS_MODE=normal "${helper}" close '{abc-123},{def-456}'
KRYSTALOS_MODE=normal "${helper}" minimize '{abc-123}'
KRYSTALOS_MODE=normal "${helper}" minimize '{abc-123},{def-456}'
KRYSTALOS_MODE=normal "${helper}" maximize '{abc-123}'
KRYSTALOS_MODE=normal "${helper}" restore '{abc-123}'
KRYSTALOS_MODE=normal "${helper}" move-to '{abc-123}' 40 -20
KRYSTALOS_MODE=normal "${helper}" refresh '{abc-123}'

grep -q 'target.closeWindow()' "${tmpdir}/kwin-scripts" \
    || fail "close action was not generated"
grep -q 'target.minimized = true' "${tmpdir}/kwin-scripts" \
    || fail "minimize action was not generated"
grep -q 'target.minimized = false' "${tmpdir}/kwin-scripts" \
    || fail "restore action was not generated"
grep -q 'target.setMaximize(true, true)' "${tmpdir}/kwin-scripts" \
    || fail "maximize action was not generated"
grep -q 'target.frameGeometry = { x: 40, y: -20' "${tmpdir}/kwin-scripts" \
    || fail "move-to action was not generated"
! grep -q 'slotWindowMove' "${tmpdir}/kwin-scripts" \
    || fail "vibrating interactive move was reintroduced"
grep -q 'id = "{abc-123}"' "${tmpdir}/kwin-scripts" \
    || fail "window id was not passed to the KWin script"
grep -q 'id = "{abc-123},{def-456}"' "${tmpdir}/kwin-scripts" \
    && grep -q 'var ids = id.split(",")' "${tmpdir}/kwin-scripts" \
    || fail "grouped window ids were not passed to the KWin script"
grep -q 'w.resourceClass === "org.quickshell"' "${tmpdir}/kwin-scripts" \
    || fail "window snapshot leaks Quickshell's own toplevels into the dock"
grep -q 'Script9 org.kde.kwin.Script.run' "${tmpdir}/qdbus-calls" \
    || fail "generated KWin script was not run"
grep -q 'unloadScript krystalos_action_' "${tmpdir}/qdbus-calls" \
    || fail "generated KWin script was not unloaded"

# Invalid actions must be rejected without touching either compositor.
if "${helper}" invalid >/dev/null 2>&1; then
    fail "invalid action was accepted"
fi
if "${helper}" move '{abc-123}' >/dev/null 2>&1; then
    fail "removed interactive move action was accepted"
fi

printf 'krystalos-window-action: all tests passed\n'
