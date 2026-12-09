// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// The two KrystalOS dock pills as one centered group. The controls pill holds
// Start, Search and Dashboard; the application pill holds pins and running
// applications. They share a gap but are separate layer-shell surfaces.
import Quickshell
import QtQuick
import qs.common as KM

Scope {
    id: root

    property var modelData
    property bool glass: KM.Palette.glass

    readonly property string edge: KM.KrystalDockSettings.edge
    readonly property bool smartHide: KM.KrystalDockSettings.smartHide
    readonly property bool vertical: edge === "left" || edge === "right"
    readonly property real gap: KM.Metrics.spaceMd
    readonly property real controlsSpan: root.vertical
        ? controlsPanel.implicitHeight : controlsPanel.implicitWidth
    readonly property real appsSpan: root.vertical
        ? appsPanel.implicitHeight : appsPanel.implicitWidth
    readonly property real totalSpan: controlsSpan
        + (appsSpan > 0 ? gap + appsSpan : 0)
    readonly property real screenSpan: root.vertical
        ? (root.modelData ? root.modelData.height : 0)
        : (root.modelData ? root.modelData.width : 0)
    readonly property real groupStart: screenSpan > totalSpan
        ? Math.round((screenSpan - totalSpan) / 2) : 0

    // Current dock footprint on the screen. Smart hide uses this to decide
    // whether any ordinary window is touching the dock.
    readonly property real dockThickness: KM.KrystalDockSettings.height
    readonly property rect dockRect: {
        const s = root.modelData;
        if (!s)
            return Qt.rect(0, 0, 0, 0);
        const margin = KM.KrystalDockSettings.edgeMargin;
        const panelInset = (KM.KrystalPanelTheme.edge === root.edge)
            ? KM.KrystalPanelTheme.panelHeight : 0;
        if (root.edge === "bottom")
            return Qt.rect(s.x + root.groupStart,
                s.y + s.height - margin - root.dockThickness - panelInset,
                root.totalSpan, root.dockThickness);
        if (root.edge === "top")
            return Qt.rect(s.x + root.groupStart,
                s.y + margin + panelInset,
                root.totalSpan, root.dockThickness);
        if (root.edge === "left")
            return Qt.rect(s.x + margin + panelInset,
                s.y + root.groupStart,
                root.dockThickness, root.totalSpan);
        return Qt.rect(s.x + s.width - margin - root.dockThickness - panelInset,
            s.y + root.groupStart,
            root.dockThickness, root.totalSpan);
    }

    readonly property bool windowTouchesDock: {
        // Force a dependency on the window snapshot, not just the model object.
        const revision = KM.WindowModel.revision;
        const wins = KM.WindowModel.windows;
        const d = root.dockRect;
        for (let i = 0; i < wins.count; i++) {
            const w = wins.get(i);
            if (w.winMinimized)
                continue;
            const overlapX = w.winX < d.x + d.width
                && w.winX + w.winWidth > d.x;
            const overlapY = w.winY < d.y + d.height
                && w.winY + w.winHeight > d.y;
            if (overlapX && overlapY)
                return true;
        }
        return false;
    }

    readonly property bool revealed:
        !root.smartHide || !root.windowTouchesDock

    KrystalDockWindow {
        id: controlsPanel
        modelData: root.modelData
        section: "controls"
        glass: root.glass
        groupStart: root.groupStart
        revealed: root.revealed
    }

    KrystalDockWindow {
        id: appsPanel
        modelData: root.modelData
        section: "applications"
        glass: root.glass
        groupStart: root.groupStart + controlsSpan
            + (appsSpan > 0 ? gap : 0)
        revealed: root.revealed
    }
}
