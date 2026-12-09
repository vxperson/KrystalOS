#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-only
# Copyright (C) 2026 vxperson and mohamadaltailouny-ux
# Install the KrystalOS desktop base into a rootfs (or the live system).
set -euo pipefail

krystalos_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
destdir="${DESTDIR:-}"

install -Dm755 "${krystalos_root}/bin/krystalos-mode"           "${destdir}/usr/local/bin/krystalos-mode"
install -Dm755 "${krystalos_root}/bin/krystalos-shell"          "${destdir}/usr/local/bin/krystalos-shell"
install -Dm755 "${krystalos_root}/bin/krystalos-session"        "${destdir}/usr/local/bin/krystalos-session"
install -Dm755 "${krystalos_root}/bin/krystalos-window-action"  "${destdir}/usr/local/bin/krystalos-window-action"
install -Dm755 "${krystalos_root}/bin/krystalos-app-scan"       "${destdir}/usr/local/bin/krystalos-app-scan"
install -Dm755 "${krystalos_root}/bin/krystalos-meta-tap"       "${destdir}/usr/local/bin/krystalos-meta-tap"
install -Dm755 "${krystalos_root}/bin/krystalos-workspaces"     "${destdir}/usr/local/bin/krystalos-workspaces"
install -Dm755 "${krystalos_root}/bin/krystalos-status"         "${destdir}/usr/local/bin/krystalos-status"
install -Dm755 "${krystalos_root}/bin/krystalos-theme"          "${destdir}/usr/local/bin/krystalos-theme"

install -Dm644 "${krystalos_root}/config/quickshell/krystalos-normal/shell.qml" \
    "${destdir}/etc/xdg/quickshell/krystalos-normal/shell.qml"
install -Dm644 "${krystalos_root}/config/quickshell/krystalos-light/shell.qml" \
    "${destdir}/etc/xdg/quickshell/krystalos-light/shell.qml"
for module in "${krystalos_root}"/config/quickshell/common/*.qml; do
    install -Dm644 "${module}" \
        "${destdir}/etc/xdg/quickshell/common/$(basename -- "${module}")"
done
# Appearance presets were folded into the accent picker and Effects became an
# Appearance sub-tab; drop the old pages from upgraded installs.
rm -f -- "${destdir}/etc/xdg/quickshell/common/KrystalSettingsThemesPage.qml"
rm -f -- "${destdir}/etc/xdg/quickshell/common/KrystalSettingsEffectsPage.qml"
rm -f -- "${destdir}/etc/xdg/quickshell/common/KrystalSettingsWindowsPage.qml"
# Bundled KrystalOS artwork. Keeping it in one directory lets the future
# Settings app replace a single file without editing any QML view.
for icon in "${krystalos_root}"/config/quickshell/icons/*; do
    install -Dm644 "${icon}" \
        "${destdir}/etc/xdg/quickshell/icons/$(basename -- "${icon}")"
done
for wallpaper in "${krystalos_root}"/config/quickshell/wallpapers/*; do
    install -Dm644 "${wallpaper}" \
        "${destdir}/etc/xdg/quickshell/wallpapers/$(basename -- "${wallpaper}")"
done
# Old single-wallpaper builds must not keep an unreferenced image behind.
rm -f -- "${destdir}/etc/xdg/quickshell/wallpapers/default.jpg"
install -Dm644 "${krystalos_root}/config/glass.conf" \
    "${destdir}/etc/xdg/krystalos/glass.conf"
install -Dm644 "${krystalos_root}/config/gtk/gtk.css" \
    "${destdir}/etc/xdg/krystalos/gtk/gtk.css"
install -Dm644 "${krystalos_root}/config/kwin/krystalos-window-bridge.js" \
    "${destdir}/etc/xdg/krystalos/kwin/krystalos-window-bridge.js"
# Native KWin decoration used in normal mode. It must be a real window frame
# so dragging and stacking behave like the rest of the desktop.
install -Dm644 "${krystalos_root}/config/kwin/decorations/krystalos/metadata.json" \
    "${destdir}/usr/share/kwin/decorations/krystalos/metadata.json"
for qml in "${krystalos_root}"/config/kwin/decorations/krystalos/contents/ui/*.qml; do
    install -Dm644 "${qml}" \
        "${destdir}/usr/share/kwin/decorations/krystalos/contents/ui/$(basename -- "${qml}")"
done
# The KWin decoration reads the shared icon directory installed above, so
# bundled app artwork still has one replaceable source.
# FrameSvg needs this nine-slice mask to hand KWin a QRegion for backdrop blur.
install -Dm644 "${krystalos_root}/config/kwin/decorations/krystalos/contents/ui/mask.svg" \
    "${destdir}/usr/share/kwin/decorations/krystalos/contents/ui/mask.svg"
# Remove the temporary second copy used by an earlier live-reload experiment.
rm -rf -- "${destdir}/usr/share/kwin/decorations/krystalos-refresh"
# Quickshell module imports must live inside each config folder. Symlinks let
# both modes share one canonical copy of the modules.
for mode in krystalos-normal krystalos-light; do
    ln -sfn ../common "${destdir}/etc/xdg/quickshell/${mode}/common"
done
install -Dm644 "${krystalos_root}/config/sway/config" \
    "${destdir}/etc/xdg/sway/config"

# Bottom-corner rounding is a real KWin effect, so it has to be compiled for
# the compositor that will load it. Keep the source in the image too so it can
# be rebuilt by hand after a KWin upgrade.
effect_src="${krystalos_root}/kwin/krystalos-bottom-corners"
for source_file in CMakeLists.txt metadata.json plugin.cpp; do
    install -Dm644 "${effect_src}/${source_file}" \
        "${destdir}/usr/local/share/krystalos/kwin/krystalos-bottom-corners/${source_file}"
done
if command -v cmake >/dev/null 2>&1 && command -v ninja >/dev/null 2>&1; then
    # Build in a throwaway directory. install.sh often runs through sudo, and a
    # persistent build tree under the checkout would become root-owned and make
    # the next unprivileged build-kwin-effect.sh run fail.
    effect_build="$(mktemp -d "${TMPDIR:-/tmp}/krystalos-kwin-effect.XXXXXX")"
    trap 'rm -rf -- "${effect_build}"' EXIT
    cmake -S "${effect_src}" -B "${effect_build}" -G Ninja \
        -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/usr
    cmake --build "${effect_build}"
    DESTDIR="${destdir}" cmake --install "${effect_build}"
else
    printf 'WARNING: cmake/ninja unavailable; KWin bottom-corner effect was not built\n' >&2
fi

# Migration from the pre-rename LuminOS layout. Fresh installs have none of
# these paths; upgrades remove them so old and new sessions cannot mix. The
# shared QML modules matter most: leaving Lumin* modules beside the renamed
# files lets a running pre-rename shell hot-reload half of the new config.
rm -f -- "${destdir}"/usr/local/bin/luminos-*
rm -rf -- "${destdir}/usr/local/share/luminos"
rm -rf -- "${destdir}/etc/xdg/luminos"
rm -rf -- "${destdir}/etc/xdg/quickshell/luminos-normal"
rm -rf -- "${destdir}/etc/xdg/quickshell/luminos-light"
rm -f -- "${destdir}"/etc/xdg/quickshell/common/Lumin*.qml
rm -f -- "${destdir}"/etc/xdg/quickshell/common/GlassLumin*.qml
rm -f -- "${destdir}"/etc/xdg/quickshell/icons/lumin*.png
rm -f -- "${destdir}"/etc/xdg/quickshell/wallpapers/lumin*.jpg
rm -rf -- "${destdir}/usr/share/kwin/decorations/luminos"
find "${destdir}/usr/lib" "${destdir}/usr/lib64" \
    -path '*/kwin/effects/plugins/libluminosbottomcorners.so' -delete \
    2>/dev/null || true

printf 'Installed KrystalOS desktop base into %s\n' "${destdir:-/}"
if [[ "${destdir}" == "/" ]]; then
    printf 'Restart the session to load the renamed config and window modules.\n'
fi
