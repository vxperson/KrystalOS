// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Local-only slider used by the quick actions placeholder. It updates its own
// value for preview purposes; wiring it to PipeWire or the backlight comes
// with the real action backend.
import QtQuick
import qs.common as KM

Item {
    id: root

    property string glyph: ""
    property string label: ""
    property real value: 0.5

    implicitHeight: 44

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: KM.KrystalPanelTheme.hover
        opacity: 0.72
        border {
            width: 1
            color: KM.KrystalPanelTheme.pillBorder
        }
    }

    Text {
        anchors {
            left: parent.left
            leftMargin: KM.Metrics.spaceSm
            verticalCenter: parent.verticalCenter
        }
        text: root.glyph
        color: KM.KrystalPanelTheme.text
        font.pixelSize: 16
    }

    Text {
        id: label
        anchors {
            left: parent.left
            leftMargin: 30
            verticalCenter: parent.verticalCenter
        }
        text: root.label
        color: KM.KrystalPanelTheme.text
        opacity: 0.8
        font.pixelSize: 10
    }

    Text {
        id: percent
        anchors {
            right: parent.right
            rightMargin: KM.Metrics.spaceSm
            verticalCenter: parent.verticalCenter
        }
        text: Math.round(root.value * 100) + "%"
        color: KM.KrystalPanelTheme.text
        opacity: 0.6
        font.pixelSize: 9
    }

    Item {
        id: track
        anchors {
            left: label.right
            leftMargin: KM.Metrics.spaceSm
            right: percent.left
            rightMargin: KM.Metrics.spaceSm
            verticalCenter: parent.verticalCenter
        }
        height: 18

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 6
            radius: 3
            color: KM.KrystalPanelTheme.pillBorder
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, Math.min(parent.width,
                parent.width * root.value))
            height: 6
            radius: 3
            color: KM.KrystalPanelTheme.accent
        }

        Rectangle {
            x: Math.max(0, Math.min(parent.width - width,
                parent.width * root.value - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            radius: 6
            color: "#f5f7fa"
            border {
                width: 1
                color: KM.KrystalPanelTheme.pillBorder
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onPressed: mouse => root.value = Math.max(0,
                Math.min(1, mouse.x / width))
            onPositionChanged: mouse => {
                if (pressed)
                    root.value = Math.max(0, Math.min(1, mouse.x / width));
            }
        }
    }
}
