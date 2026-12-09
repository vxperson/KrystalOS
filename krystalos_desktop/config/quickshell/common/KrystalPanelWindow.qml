// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Top panel surface. It spans the first screen and stays above ordinary
// windows; the calendar and quick-action popups are separate windows.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common as KM

PanelWindow {
    id: root

    property var modelData
    screen: modelData

    aboveWindows: true
    // Reserve the top strip so maximized windows stop at the panel instead of
    // drawing underneath it.
    exclusionMode: ExclusionMode.Auto
    exclusiveZone: KM.KrystalPanelTheme.panelHeight
    focusable: false
    surfaceFormat.opaque: false
    color: "transparent"

    readonly property bool bottom: KM.KrystalPanelTheme.edge === "bottom"

    anchors {
        left: true
        right: true
        top: !root.bottom
        bottom: root.bottom
    }

    implicitHeight: KM.KrystalPanelTheme.panelHeight

    readonly property alias panelItem: panel

    KM.KrystalPanel {
        id: panel
        anchors.fill: parent
    }

    BackgroundEffect.blurRegion: KM.Palette.glass
        ? panelBlur : null

    Region {
        id: panelBlur
        item: panel
        radius: 0
    }

    Component.onCompleted: {
        KM.KrystalPanelHost.barItem = panel;
        KM.KrystalPanelHost.barWindow = root;
    }
    Component.onDestruction: {
        if (KM.KrystalPanelHost.barItem === panel)
            KM.KrystalPanelHost.barItem = null;
        if (KM.KrystalPanelHost.barWindow === root)
            KM.KrystalPanelHost.barWindow = null;
    }
}
