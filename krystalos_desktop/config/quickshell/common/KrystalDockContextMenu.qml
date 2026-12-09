// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Right-click menu for a pinned or running application in the dock. Placement
// is orientation-aware because the dock can eventually sit on any screen edge.
import QtQuick
import qs.common as KM

KM.KrystalContextMenuWindow {
    id: root

    property var entry: null

    onOpenChanged: {
        if (root.open) {
            KM.KrystalDockState.dockContextOpen = true;
        } else {
            root.entry = null;
            KM.KrystalDockState.closeDockContext();
        }
    }

    // The shared state is also cleared by a click anywhere in the dock or on
    // the full-screen catcher, so close this popup when it flips false.
    Connections {
        target: KM.KrystalDockState
        function onDockContextOpenChanged() {
            if (!KM.KrystalDockState.dockContextOpen && root.open)
                root.close();
        }
    }

    function show(anchor, point, target) {
        if (!anchor || !target)
            return;
        root.entry = target;
        root.anchorItem = anchor;

        const actions = [];
        // Pins are addressed by their desktop-entry id (or native id for
        // KrystalOS apps), which is exactly what KrystalDockPins stores.
        if (target.pinned) {
            actions.push({
                label: "Unpin from dock",
                hint: "",
                run: function() {
                    KM.KrystalDockPins.unpin({ id: target.id });
                }
            });
        } else if (target.desktopId || target.nativeId) {
            actions.push({
                label: "Pin to dock",
                hint: "",
                run: function() {
                    KM.KrystalDockPins.pin({
                        id: target.nativeId || target.desktopId,
                        name: target.label,
                        icon: target.icon,
                        desktopFile: target.desktopFile
                    });
                }
            });
        }
        if (target.running) {
            actions.push({
                label: "Close app",
                hint: "",
                run: function() { KM.KrystalDockRunning.close(target); }
            });
            actions.push({
                label: "View process",
                hint: "",
                run: function() { KM.KrystalDockRunning.viewProcess(target); }
            });
        }
        root.actions = actions;
        root.selectedIndex = 0;

        const gap = KM.Metrics.spaceSm;
        const edge = KM.KrystalDockSettings.edge;
        if (edge === "left" || edge === "right") {
            root.menuY = Math.max(0, Math.min(
                point.y - root.menuHeight / 2,
                Math.max(0, anchor.height - root.menuHeight)
            ));
            root.menuX = edge === "left"
                ? anchor.width + gap
                : -root.menuWidth - gap;
        } else {
            root.menuX = Math.max(0, Math.min(
                point.x - root.menuWidth / 2,
                Math.max(0, anchor.width - root.menuWidth)
            ));
            root.menuY = edge === "top"
                ? anchor.height + gap
                : -root.menuHeight - gap;
        }

        root.open = true;
        root.anchor.updateAnchor();
    }
}
