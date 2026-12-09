// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Layer-shell window for one KrystalOS dock section. The KrystalOS dock is two
// pills: the shell controls and the application strip. Each is its own surface
// so pointer events in the gap between them still reach normal windows.
//
// PanelWindow supports edge anchors only, so the pair computes where this
// section starts and passes groupStart here.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.common as KM

PanelWindow {
    id: root

    property var modelData
    property string section: "applications"
    property bool glass: false
    property bool revealed: true
    // Offset from the screen edge along the dock axis, calculated by the pair.
    property real groupStart: 0

    screen: modelData

    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    surfaceFormat.opaque: false
    color: "transparent"
    visible: root.shown && root.revealed

    readonly property string edge: KM.KrystalDockSettings.edge
    readonly property bool vertical: edge === "left" || edge === "right"
    readonly property bool horizontalEdge: edge === "bottom" || edge === "top"
    readonly property alias dockItem: dock.dockItem
    readonly property bool hovered: dock.hovered
    readonly property real hiddenShift:
        KM.KrystalDockSettings.smartHide && !root.revealed
            ? (root.vertical ? root.implicitWidth : root.implicitHeight)
                + KM.KrystalDockSettings.edgeMargin + 12
            : 0
    // The application pill disappears when there is nothing to show, leaving
    // the controls pill centered on its own.
    readonly property bool shown: dock.entries.length > 0
    // Do not let a bottom/top panel overlap the dock when both share an edge.
    readonly property real panelInset: {
        if (KM.KrystalPanelTheme.edge === "bottom" && root.edge === "bottom")
            return KM.KrystalPanelTheme.panelHeight;
        if (KM.KrystalPanelTheme.edge === "top" && root.edge === "top")
            return KM.KrystalPanelTheme.panelHeight;
        return 0;
    }

    implicitWidth: !root.shown ? 0
        : root.vertical
            ? Math.max(KM.KrystalDockSettings.height, dock.contentWidth)
            : dock.contentWidth
    implicitHeight: !root.shown ? 0
        : root.vertical
            ? dock.contentHeight
            : Math.max(KM.KrystalDockSettings.height, dock.contentHeight)

    anchors.left: root.horizontalEdge || root.edge === "left"
    anchors.right: root.edge === "right"
    anchors.top: root.edge === "top" || root.vertical
    anchors.bottom: root.edge === "bottom"

    margins.left: (root.horizontalEdge
        ? Math.round(root.groupStart)
        : root.edge === "left" ? KM.KrystalDockSettings.edgeMargin : 0)
        - root.hiddenShift
    margins.right: (root.edge === "right" ? KM.KrystalDockSettings.edgeMargin : 0)
        - root.hiddenShift
    margins.top: (root.edge === "top"
        ? KM.KrystalDockSettings.edgeMargin + root.panelInset
        : root.vertical ? Math.round(root.groupStart) : 0)
        - root.hiddenShift
    margins.bottom: (root.edge === "bottom"
        ? KM.KrystalDockSettings.edgeMargin + root.panelInset : 0)
        - root.hiddenShift

    KM.KrystalDock {
        id: dock
        anchors.fill: parent
        section: root.section
    }

    BackgroundEffect.blurRegion: root.glass && root.shown ? dockBlur : null

    Region {
        id: dockBlur
        item: dock.dockItem
        radius: dock.dockItem.radius
    }
}
