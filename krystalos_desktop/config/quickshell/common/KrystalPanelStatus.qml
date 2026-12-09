// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Panel status monitor. krystalos-status streams CPU and memory percentages;
// clicking the monitor opens the quick-action popup.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common as KM

Rectangle {
    id: root

    property int cpu: 0
    property int mem: 0

    implicitWidth: label.implicitWidth + KM.Metrics.spaceMd * 2
    implicitHeight: KM.KrystalPanelTheme.pillHeight
    radius: KM.KrystalPanelTheme.controlRadius
    color: hover.containsMouse
        ? KM.KrystalPanelTheme.hover : KM.KrystalPanelTheme.pill
    border {
        width: 1
        color: hover.containsMouse
            ? KM.KrystalPanelTheme.accent : KM.KrystalPanelTheme.pillBorder
    }

    Behavior on color {
        ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
    }

    Process {
        id: statusProcess
        running: true
        command: ["krystalos-status"]
        stdout: SplitParser {
            onRead: data => {
                try {
                    const value = JSON.parse(data);
                    if (value) {
                        root.cpu = Number(value.cpu) || 0;
                        root.mem = Number(value.mem) || 0;
                    }
                } catch (e) {}
            }
        }
        stderr: SplitParser { onRead: data => {} }
    }

    Text {
        id: label
        anchors.centerIn: parent
        text: "CPU " + root.cpu + "%   RAM " + root.mem + "%"
        color: KM.KrystalPanelTheme.text
        font.pixelSize: 10
    }

    MouseArea {
        id: hover
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: KM.KrystalDockState.togglePanelPopup("actions")
    }
}
