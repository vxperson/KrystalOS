// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Right-click menu for Start's real applications. Coordinates are local to the
// Start surface, so callers should use mapToItem(startMenu, mouse.x, mouse.y).
// Pin/unpin state lives in KrystalDockPins, which the dock renders directly to
// the right of Start, Search and Dashboard.
import QtQuick
import Quickshell
import qs.common as KM

KM.KrystalContextMenuWindow {
    id: root

    property var app: null

    onOpenChanged: {
        if (!root.open)
            root.app = null;
    }

    function dirOf(path) {
        const value = String(path || "");
        const slash = value.lastIndexOf("/");
        return slash > 0 ? value.slice(0, slash) : "/";
    }

    function show(px, py, targetApp) {
        if (!targetApp) return;
        const target = targetApp;
        const nativeId = KM.KrystalNativeApps.ids.indexOf(String(target.id || "")) >= 0
            ? String(target.id) : "";
        root.app = target;

        const rows = [{
            label: "Open",
            hint: "Enter",
            run: function() {
                if (nativeId) KM.KrystalNativeApps.launch(nativeId);
                else KM.KrystalAppModel.launch(target);
                KM.KrystalDockState.close();
            }
        }, {
            label: KM.KrystalDockPins.isPinned(target) ? "Unpin from dock" : "Pin to dock",
            hint: "",
            accent: true,
            run: function() { KM.KrystalDockPins.toggle(target); }
        }];

        if (!nativeId && target.desktopFile) {
            rows.push({
                label: "Open With…",
                hint: "",
                run: function() {
                    Quickshell.execDetached({
                        command: ["/usr/bin/xdg-open", target.desktopFile]
                    });
                }
            });
            rows.push({
                label: "Open file location",
                hint: "",
                run: function() {
                    Quickshell.execDetached({
                        command: ["/usr/bin/xdg-open", root.dirOf(target.desktopFile)]
                    });
                }
            });
            rows.push({
                label: "Copy name",
                hint: "",
                run: function() { Quickshell.clipboardText = String(target.name || ""); }
            });
            rows.push({
                label: "Copy command",
                hint: "",
                run: function() { Quickshell.clipboardText = String(target.exec || ""); }
            });
            rows.push({
                label: "Copy desktop entry path",
                hint: "",
                run: function() { Quickshell.clipboardText = String(target.desktopFile); }
            });
        }

        root.actions = rows;
        place(px, py, rows.length);
    }

}
