#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 vxperson and mohamadaltailouny-ux
# Verify mode selection and clean compositor shutdown on a termination signal.
# Ctrl+C (SIGINT) shares the on_signal path with SIGTERM; a shell script started
# with & has SIGINT ignored on entry, so this test uses SIGTERM.
set -euo pipefail

krystalos_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
tmpdir="$(mktemp -d)"
trap 'rm -rf -- "${tmpdir}"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }

mkdir -p "${tmpdir}/fakebin" "${tmpdir}/runtime" "${tmpdir}/config"
chmod 700 "${tmpdir}/runtime"

cat >"${tmpdir}/fakebin/qs" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\${XDG_CONFIG_HOME:-}" >"${tmpdir}/effective-config-home"
printf '%s\n' "\${KRYSTALOS_USER_CONFIG_HOME:-}" >"${tmpdir}/user-config-home"
if grep -q 'test-gtk-frame-rule' "\${XDG_CONFIG_HOME}/gtk-4.0/gtk.css" 2>/dev/null; then
    printf 'gtk-css-installed\n' >"${tmpdir}/gtk-css-installed"
fi
if grep -q 'user-gtk-css' "\${XDG_CONFIG_HOME}/gtk-4.0/krystalos-user.css" 2>/dev/null; then
    printf 'user-gtk-css-preserved\n' >"${tmpdir}/user-gtk-css-preserved"
fi
printf '%s\n' "\${DISPLAY:-}" >"${tmpdir}/shell-display"
printf '%s\n' "\${XAUTHORITY:-}" >"${tmpdir}/shell-xauthority"
exit 0
EOF
cat >"${tmpdir}/fakebin/kwin_wayland_wrapper" <<EOF
#!/usr/bin/env bash
printf 'X-Server started on display :99\n'
exec kwin_wayland "\$@"
EOF
cat >"${tmpdir}/fakebin/systemctl" <<EOF
#!/usr/bin/env bash
if [[ "\$*" == "--user show-environment" ]]; then
    printf 'DISPLAY=:99\nXAUTHORITY=${tmpdir}/fake-xauth\n'
fi
EOF
cat >"${tmpdir}/fakebin/busctl" <<'EOF'
#!/usr/bin/env bash
[[ "$*" == "--user status org.kde.KWinWrapper" ]]
EOF
cat >"${tmpdir}/fakebin/kwin_wayland" <<EOF
#!/usr/bin/env bash
if [[ -n "\${KRYSTALOS_TEST_HANG:-}" ]]; then
    printf 'started\n' >"${tmpdir}/compositor_started"
    printf 'kwin-stderr-marker\n' >&2
    grep -q '^Autolock=false' "\${XDG_CONFIG_HOME}/kscreenlockerrc" \
        && printf 'lock-disabled\n' >"${tmpdir}/lock-disabled"
    grep -q '^BusyCursor=false' "\${XDG_CONFIG_HOME}/klaunchrc" \
        && grep -q '^Bouncing=false' "\${XDG_CONFIG_HOME}/klaunchrc" \
        && printf 'launch-feedback-disabled\n' >"${tmpdir}/launch-feedback-disabled"
    grep -q '^ElectricBorders=0' "\${XDG_CONFIG_HOME}/kwinrc" \
        && grep -q '^TopRight=None' "\${XDG_CONFIG_HOME}/kwinrc" \
        && grep -q '^BorderActivate=9' "\${XDG_CONFIG_HOME}/kwinrc" \
        && printf 'hot-corners-disabled\n' >"${tmpdir}/hot-corners-disabled"
    grep -q '^tiles=.*"tiles":\[\]' "\${XDG_CONFIG_HOME}/kwinrc" \
        && printf 'tiling-cleared\n' >"${tmpdir}/tiling-cleared"
    grep -q '^tileseditorEnabled=false' "\${XDG_CONFIG_HOME}/kwinrc" \
        && printf 'tiling-disabled\n' >"${tmpdir}/tiling-disabled"
    grep -q '^libkrystalosbottomcornersEnabled=true' "\${XDG_CONFIG_HOME}/kwinrc" \
        && printf 'bottom-corners-enabled\n' >"${tmpdir}/bottom-corners-enabled"
    grep -q '^Placement=Smart' "\${XDG_CONFIG_HOME}/kwinrc" \
        && printf 'smart-placement\n' >"${tmpdir}/smart-placement"
    printf '%s\n' "\${XDG_CONFIG_HOME:-}" >"${tmpdir}/kwin-config-home"
    printf '%s\n' "\${QT_PLUGIN_PATH:-}" >"${tmpdir}/qt-plugin-path"
    grep -q '^library=org.kde.kwin.aurorae' "\${XDG_CONFIG_HOME}/kwinrc" \
        && grep -q '^theme=krystalos' "\${XDG_CONFIG_HOME}/kwinrc" \
        && printf 'decoration-configured\n' >"${tmpdir}/decoration-configured"
    grep -q '^decorationpolicy=server' "\${XDG_CONFIG_HOME}/kwinrulesrc" \
        && printf 'csd-forced\n' >"${tmpdir}/csd-forced"
    grep -q '^count=1$' "\${XDG_CONFIG_HOME}/kwinrulesrc" \
        && ! grep -q '^position=' "\${XDG_CONFIG_HOME}/kwinrulesrc" \
        && ! grep -q '^size=' "\${XDG_CONFIG_HOME}/kwinrulesrc" \
        && printf 'native-windows-movable\n' >"${tmpdir}/native-windows-movable"
    printf '%s\n' "\${KRYSTALOS_NATIVE_TITLEBARS:-}" >"${tmpdir}/native-titlebars"
    printf '%s\n' "\${XDG_DATA_DIRS:-}" >"${tmpdir}/xdg-data-dirs"
    trap '' INT
    trap 'printf "terminated\n" >"${tmpdir}/compositor"; exit 0' TERM
    while true; do sleep 0.1; done
fi
# Give the background bridge loader a moment to run before the session exits.
sleep 0.3
printf 'kwin\n' >"${tmpdir}/compositor"
EOF
cat >"${tmpdir}/fakebin/sway" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\${*}" >"${tmpdir}/sway-args"
# Let the stub Quickshell run before the session tears itself down.
sleep 0.3
printf 'sway\n' >"${tmpdir}/compositor"
EOF
# Real swaymsg shells out to "sway --get-socketpath", which would overwrite
# the captured launch arguments. Stub an output response so output detection
# completes immediately.
cat >"${tmpdir}/fakebin/swaymsg" <<'EOF'
#!/usr/bin/env bash
printf '[{"name":"test-output"}]\n'
EOF
cat >"${tmpdir}/fakebin/qdbus6" <<EOF
#!/usr/bin/env bash
printf '%s\n' "\$*" >>"${tmpdir}/qdbus-calls"
case "\$*" in
    *loadScript*) printf '7\n' ;;
    *) printf 'ok\n' ;;
esac
EOF
chmod +x "${tmpdir}/fakebin/"*
printf '# test config\n' >"${tmpdir}/sway-config"
cat >"${tmpdir}/config/kwinrc" <<'EOF'
[Tiling][desktop][output]
padding=4
tiles={"layoutDirection":"horizontal","tiles":[{"width":0.25},{"width":0.5},{"width":0.25}]}

[ElectricBorders]
TopRight[$i]=ShowDesktop

[Effect-overview]
BorderActivate=3

[Other]
keep=1
EOF
cat >"${tmpdir}/config/klaunchrc" <<'EOF'
[FeedbackStyle]
BusyCursor=true

[BusyCursorSettings]
Bouncing=true
EOF
mkdir -p "${tmpdir}/config/kwin" "${tmpdir}/config/gtk" \
    "${tmpdir}/config/gtk-4.0" "${tmpdir}/plugins"
printf '// test bridge\n' >"${tmpdir}/config/kwin/krystalos-window-bridge.js"
printf '/* test-gtk-frame-rule */\n' >"${tmpdir}/config/gtk/gtk.css"
printf '/* user-gtk-css */\n' >"${tmpdir}/config/gtk-4.0/gtk.css"

# A socket file lets krystalos-shell skip its wait loop immediately.
perl -MIO::Socket::UNIX -e \
    'IO::Socket::UNIX->new(Local => $ARGV[0], Listen => 1) or die $!' \
    "${tmpdir}/runtime/wayland-test"

export PATH="${tmpdir}/fakebin:${PATH}"
export XDG_CONFIG_HOME="${tmpdir}/config"
export KRYSTALOS_CONFIG_DIR="${tmpdir}/config"
export XDG_RUNTIME_DIR="${tmpdir}/runtime"
export DBUS_SESSION_BUS_ADDRESS="unix:path=/dev/null"
export KRYSTALOS_WAYLAND_DISPLAY="wayland-test"
export KRYSTALOS_SWAY_CONFIG="${tmpdir}/sway-config"

"${krystalos_root}/bin/krystalos-mode" set light >/dev/null

run_session() {
    rm -f -- "${tmpdir}/compositor" "${tmpdir}/shell-display" \
        "${tmpdir}/shell-xauthority"
    "${krystalos_root}/bin/krystalos-session" >/dev/null 2>&1 || true
    cat "${tmpdir}/compositor" 2>/dev/null || printf 'none\n'
}

[[ "$(KRYSTALOS_MODE=normal run_session)" == "kwin" ]] \
    || fail "explicit normal mode did not select KWin"
grep -q "loadScript ${tmpdir}/config/kwin/krystalos-window-bridge.js krystalos_window_bridge" \
    "${tmpdir}/qdbus-calls" || fail "KWin window bridge was not loaded"
grep -q "Script7 org.kde.kwin.Script.run" "${tmpdir}/qdbus-calls" \
    || fail "KWin window bridge was not run"
[[ "$(cat "${tmpdir}/shell-display" 2>/dev/null || true)" == ":99" ]] \
    || fail "Quickshell did not inherit the Xwayland DISPLAY"
[[ "$(cat "${tmpdir}/shell-xauthority" 2>/dev/null || true)" == "${tmpdir}/fake-xauth" ]] \
    || fail "Quickshell did not inherit the Xwayland XAUTHORITY"
rm -f -- "${tmpdir}/gtk-css-installed" "${tmpdir}/user-gtk-css-preserved" \
    "${tmpdir}/effective-config-home"
[[ "$(KRYSTALOS_MODE=light run_session)" == "sway" ]] \
    || fail "explicit light mode did not select sway"
[[ -f "${tmpdir}/gtk-css-installed" ]] \
    || fail "KrystalOS GTK frame CSS was not installed in light mode"
[[ -f "${tmpdir}/user-gtk-css-preserved" ]] \
    || fail "the user's GTK CSS was not preserved in light mode"
[[ "$(cat "${tmpdir}/effective-config-home" 2>/dev/null || true)" != "${tmpdir}/config" ]] \
    || fail "light mode did not isolate XDG_CONFIG_HOME for GTK CSS"
grep -q -- "-c ${tmpdir}/sway-config" "${tmpdir}/sway-args" \
    || fail "sway was not given the explicit KrystalOS config"
[[ "$(KRYSTALOS_MODE= run_session)" == "sway" ]] \
    || fail "empty explicit mode did not fall back to persisted light"

# Ctrl+C must be translated into a clean compositor shutdown.
rm -f -- "${tmpdir}/compositor" "${tmpdir}/compositor_started"
KRYSTALOS_MODE=normal KRYSTALOS_TEST_HANG=1 \
    KRYSTALOS_KWIN_EFFECT_DIR="${tmpdir}/plugins" \
    "${krystalos_root}/bin/krystalos-session" >/dev/null 2>&1 &
session_pid=$!

for _ in {1..50}; do
    [[ -f "${tmpdir}/compositor_started" ]] && break
    sleep 0.1
done
[[ -f "${tmpdir}/compositor_started" ]] || fail "hanging compositor never started"
grep -q 'kwin-stderr-marker' "${tmpdir}/runtime/krystalos/kwin.log" \
    || fail "KWin stderr was not captured to the bridge log"
[[ -f "${tmpdir}/lock-disabled" ]] \
    || fail "KWin screen locking was not disabled"
[[ -f "${tmpdir}/launch-feedback-disabled" ]] \
    || fail "KWin launch feedback was not disabled"
grep -q '^BusyCursor=true' "${tmpdir}/config/klaunchrc" \
    || fail "the user's real klaunchrc was modified"
[[ -f "${tmpdir}/hot-corners-disabled" ]] \
    || fail "KWin hot corners were not disabled"
kwin_config_home="$(cat "${tmpdir}/kwin-config-home" 2>/dev/null || true)"
[[ -n "${kwin_config_home}" ]] \
    || fail "KWin did not receive an isolated config home"
! grep -q '^TopRight\[\$i\]' "${kwin_config_home}/kwinrc" \
    || fail "a user immutable screen-edge action survived into the session"
grep -q '^BorderActivate=3' "${tmpdir}/config/kwinrc" \
    || fail "the user's real kwinrc was modified"
[[ -f "${tmpdir}/tiling-cleared" ]] \
    || fail "KWin tiling layout was not cleared"
[[ -f "${tmpdir}/tiling-disabled" ]] \
    || fail "KWin tiling editor was not disabled"
[[ -f "${tmpdir}/bottom-corners-enabled" ]] \
    || fail "KWin bottom-corner effect was not enabled"
grep -Fq -- "${tmpdir}/plugins" "${tmpdir}/qt-plugin-path" \
    || fail "KWin was not pointed at the KrystalOS effect plugin directory"
[[ "$(cat "${tmpdir}/native-titlebars" 2>/dev/null || true)" == "1" ]] \
    || fail "native titlebars were not enabled for normal mode"
grep -q "${tmpdir}/config" "${tmpdir}/xdg-data-dirs" 2>/dev/null \
    || fail "KWin was not pointed at the KrystalOS decoration data directory"
[[ -f "${tmpdir}/decoration-configured" ]] \
    || fail "KWin was not configured to use the KrystalOS decoration"
[[ -f "${tmpdir}/csd-forced" ]] \
    || fail "client-side decorated apps were not forced to server decorations"
[[ -f "${tmpdir}/smart-placement" ]] \
    || fail "KWin was not told to spread native apps out without geometry rules"
[[ -f "${tmpdir}/native-windows-movable" ]] \
    || fail "Normal Mode native apps have geometry rules that block moving"
[[ -f "${tmpdir}/gtk-css-installed" ]] \
    || fail "KrystalOS GTK frame CSS was not installed into the session config"
[[ -f "${tmpdir}/user-gtk-css-preserved" ]] \
    || fail "the user's GTK CSS was not preserved"
[[ "$(cat "${tmpdir}/effective-config-home" 2>/dev/null || true)" != "${tmpdir}/config" ]] \
    || fail "the session did not isolate XDG_CONFIG_HOME for GTK CSS"
[[ "$(cat "${tmpdir}/user-config-home" 2>/dev/null || true)" == "${tmpdir}/config" ]] \
    || fail "the session did not expose the real config home for persisted state"
grep -q 'user-gtk-css' "${tmpdir}/config/gtk-4.0/gtk.css" \
    || fail "the user's real gtk.css was modified"

decoration_dir="${krystalos_root}/config/kwin/decorations/krystalos/contents/ui"
grep -q 'borders.setBorders(0)' "${decoration_dir}/main.qml" \
    || fail "decoration theme does not clear the side and bottom borders"
grep -q 'borders.setTitle(barHeight)' "${decoration_dir}/main.qml" \
    || fail "decoration theme does not reserve the title bar height"
grep -q 'maximizedBorders.setBorders(0)' "${decoration_dir}/main.qml" \
    || fail "maximized theme does not clear side and bottom borders"
grep -q 'maximizedBorders.setTitle(barHeight)' "${decoration_dir}/main.qml" \
    || fail "maximized theme does not reserve the title bar height"
! grep -q 'maximizedBorders.setAllBorders(0)' "${decoration_dir}/main.qml" \
    || fail "maximized theme clears its title border and hides the bar"
! grep -q 'borders.setLeft' "${decoration_dir}/main.qml" \
    || fail "decoration theme uses QML-inaccessible border setters"
grep -q 'Only the top corners curve' "${decoration_dir}/main.qml" \
    || fail "decoration theme does not use a top-only rounded bar"
grep -q 'import QtQuick.Shapes' "${decoration_dir}/main.qml" \
    || fail "decoration theme has no shape for its top-only rounded bar"
grep -q 'PathSvg' "${decoration_dir}/main.qml" \
    || fail "decoration bar has no explicit top-corner path"
grep -q 'A 12 12 0 0 1 12 0' "${decoration_dir}/main.qml" \
    || fail "decoration bar top-left corner is not a 12 px arc"
grep -Fq 'L 0 ${titleRow.height} Z' "${decoration_dir}/main.qml" \
    || fail "decoration bar bottom edge is not square"
grep -q 'source: decoration.client.icon' "${decoration_dir}/main.qml" \
    || fail "decoration theme does not show the window icon next to the title"
grep -q 'left: iconSlot.right' "${decoration_dir}/main.qml" \
    || fail "window title is not placed next to the icon"
grep -q 'width: 84' "${decoration_dir}/main.qml" \
    || fail "control pill does not have an explicit width"
! grep -q 'width: pill.width' "${decoration_dir}/main.qml" \
    || fail "control pill width is a binding loop"
grep -q 'glyph: "maximize"' "${decoration_dir}/main.qml" \
    || fail "maximize button does not use the square glyph"
! grep -q '"restore"' "${decoration_dir}/KrystalButton.qml" \
    || fail "restore glyph was reintroduced into the decoration theme"
grep -q 'supportsMask: true' "${decoration_dir}/main.qml" \
    || fail "decoration theme does not opt into KWin backdrop blur"
grep -q 'decorationMask = blurMaskSource.mask()' "${decoration_dir}/main.qml" \
    || fail "decoration theme does not expose a QRegion blur mask"
grep -q 'enabledBorders: FrameSvg.TopBorder | FrameSvg.LeftBorder | FrameSvg.RightBorder' \
    "${decoration_dir}/main.qml" \
    || fail "decoration blur mask does not round only the top corners"
[[ -f "${decoration_dir}/mask.svg" ]] \
    || fail "decoration blur mask SVG is missing"
grep -q 'id="mask-center"' "${decoration_dir}/mask.svg" \
    || fail "decoration blur mask is not a nine-slice FrameSvg"
grep -q 'A 12,12' "${decoration_dir}/mask.svg" \
    || fail "decoration blur mask does not have rounded top corners"
grep -q 'contents/ui/mask.svg' "${krystalos_root}/install.sh" \
    || fail "decoration blur mask is not installed"
grep -q 'window.csd:not(.popup)' "${krystalos_root}/config/gtk/gtk.css" \
    || fail "GTK frame CSS does not square normal application windows"
grep -q 'config/gtk/gtk.css' "${krystalos_root}/install.sh" \
    || fail "GTK frame CSS is not installed"

# Upgrades must remove the pre-rename QML modules and assets, not just the
# branded config directories. Mixing them with the new files makes a running
# old shell hot-reload a broken half-renamed config.
grep -q 'common/Lumin\*.qml' "${krystalos_root}/install.sh" \
    || fail "installer does not remove pre-rename common QML modules"
grep -q 'icons/lumin\*.png' "${krystalos_root}/install.sh" \
    || fail "installer does not remove pre-rename icon assets"
grep -q -- '"${user_config_home}/luminos"' "${krystalos_root}/bin/krystalos-session" \
    || fail "session does not migrate pre-rename user config"
grep -q 'mv -- "${user_config_home}/luminos" "${user_config_home}/krystalos"' \
    "${krystalos_root}/bin/krystalos-session" \
    || fail "session does not preserve user state across the rename"

effect_src="${krystalos_root}/kwin/krystalos-bottom-corners"
[[ -f "${effect_src}/plugin.cpp" ]] \
    || fail "KWin bottom-corner effect source is missing"
grep -q 'KWin::BorderRadius(0, 0, cornerRadius, cornerRadius)' "${effect_src}/plugin.cpp" \
    || fail "KWin effect does not leave the top corners square"
grep -q 'internal->setBorderRadius(wanted)' "${effect_src}/plugin.cpp" \
    || fail "KWin effect does not apply KWin's native frame corner radius"
grep -q 'internal->maximizeMode() == KWin::MaximizeRestore' "${effect_src}/plugin.cpp" \
    || fail "KWin effect does not leave maximized windows square"
grep -q 'setBorderRadius(KWin::BorderRadius())' "${effect_src}/plugin.cpp" \
    || fail "KWin effect does not clear its window shape on unload"
! grep -q 'OffscreenEffect' "${effect_src}/plugin.cpp" \
    || fail "KWin effect still uses a custom offscreen shader"
! grep -q 'fragmentShader' "${effect_src}/plugin.cpp" \
    || fail "KWin effect still contains a custom fragment shader"
grep -q '"EnabledByDefault": true' "${effect_src}/metadata.json" \
    || fail "KWin effect is not enabled by default"
[[ -x "${krystalos_root}/build-kwin-effect.sh" ]] \
    || fail "KWin effect build helper is missing or not executable"
grep -q 'libkrystalosbottomcornersEnabled=true' "${krystalos_root}/bin/krystalos-session" \
    || fail "KrystalOS session does not enable the bottom-corner effect"
grep -q 'KRYSTALOS_KWIN_EFFECT_DIR' "${krystalos_root}/bin/krystalos-session" \
    || fail "KrystalOS session cannot find a development effect build"
grep -q 'kwin_wayland_wrapper' "${krystalos_root}/bin/krystalos-session" \
    || fail "KrystalOS session does not use the KWin Xwayland socket wrapper"
grep -q 'X-Server started on display' "${krystalos_root}/bin/krystalos-session" \
    || fail "KrystalOS session cannot discover the Xwayland display"
grep -q -- '--xwayland-xauthority' "${krystalos_root}/bin/krystalos-session" \
    || fail "KrystalOS session cannot discover the Xwayland Xauthority file"
grep -q 'export DISPLAY=' "${krystalos_root}/bin/krystalos-session" \
    || fail "KrystalOS session does not export DISPLAY to launched apps"
grep -q '^xwayland enable$' "${krystalos_root}/config/sway/config" \
    || fail "Light Mode does not enable Xwayland"
grep -q '^xorg-xwayland$' "${krystalos_root}/packages.x86_64" \
    || fail "Xwayland is missing from the desktop package list"
grep -q '^extra-cmake-modules$' "${krystalos_root}/packages.x86_64" \
    || fail "KWin effect build dependency is missing from the package list"
grep -q '^qt6-multimedia$' "${krystalos_root}/packages.x86_64" \
    || fail "Krystal Viewer media library is missing from the package list"
grep -q '^qt6-multimedia-ffmpeg$' "${krystalos_root}/packages.x86_64" \
    || fail "Krystal Viewer media backend is missing from the package list"
grep -q '^qt6-imageformats$' "${krystalos_root}/packages.x86_64" \
    || fail "Krystal Viewer image plugins are missing from the package list"
grep -q '^ffmpeg$' "${krystalos_root}/packages.x86_64" \
    || fail "Krystal Viewer image fallback decoder is missing from the package list"

kill -TERM "${session_pid}"
for _ in {1..50}; do
    [[ -f "${tmpdir}/compositor" ]] && break
    sleep 0.1
done
wait "${session_pid}" 2>/dev/null || true

[[ "$(cat "${tmpdir}/compositor" 2>/dev/null || true)" == "terminated" ]] \
    || fail "termination signal did not clean up the compositor"

printf 'krystalos-session: mode selection and signal cleanup tests passed\n'
