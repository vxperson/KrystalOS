// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Full-screen scrim used only by the Dashboard. Start and Search use the
// shared KrystalLauncherWindow surface instead, so they do not dim the desktop or
// cover windows outside their panel.
import QtQuick
import Quickshell
import qs.common as KM

PanelWindow {
    id: root

    property var modelData
    screen: modelData

    property bool open: false
    property int panelWidth: 680
    property int panelHeight: 580
    property bool panelCenteredVertically: false
    property bool panelFullscreen: false
    property real panelBottomMargin: KM.KrystalDockSettings.edgeMargin
        + KM.KrystalDockSettings.height + KM.Metrics.spaceSm
        + (KM.KrystalPanelTheme.edge === "bottom"
            ? KM.KrystalPanelTheme.panelHeight : 0)

    readonly property alias panelItem: panel
    readonly property alias contentItem: slot
    default property alias contentData: slot.data

    signal closeRequested()

    visible: root.open
    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore
    focusable: true
    surfaceFormat.opaque: false
    color: "transparent"

    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    onOpenChanged: {
        if (root.open) keySink.forceActiveFocus();
    }

    Item {
        id: keySink
        anchors.fill: parent
        focus: true
        Keys.enabled: true
        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                event.accepted = true;
                root.closeRequested();
            }
        }
    }

    Rectangle {
        anchors.fill: parent
        color: KM.Palette.glass ? "#990b0f14" : "#77000000"

        MouseArea {
            anchors.fill: parent
            onClicked: root.closeRequested()
        }
    }

    Rectangle {
        id: panel
        width: root.panelFullscreen ? parent.width
            : Math.min(root.panelWidth, parent.width - KM.Metrics.spaceLg * 2)
        height: root.panelFullscreen ? parent.height
            : Math.min(root.panelHeight, parent.height - KM.Metrics.spaceLg * 2)
        radius: root.panelFullscreen ? 0 : 18
        color: KM.Palette.glass ? KM.Palette.glassTint : KM.Palette.surface
        border {
            width: root.panelFullscreen ? 0 : 1
            color: KM.Palette.pillBorder
        }

        x: root.panelFullscreen ? 0 : (parent.width - width) / 2
        y: root.panelFullscreen ? 0
            : root.panelCenteredVertically ? (parent.height - height) / 2
            : parent.height - height - root.panelBottomMargin

        Item {
            id: slot
            anchors.fill: parent
        }
    }
}
