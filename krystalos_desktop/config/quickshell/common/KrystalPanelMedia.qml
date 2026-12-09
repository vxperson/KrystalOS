// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Media footer in the calendar popup. MPRIS wiring comes later; this preserves
// the cyan1de layout with an album slot, title area and playback controls.
import QtQuick
import qs.common as KM

Rectangle {
    id: root

    width: 644
    height: 76
    radius: KM.KrystalPanelTheme.pillRadius
    color: KM.KrystalPanelTheme.pill
    border {
        width: 1
        color: KM.KrystalPanelTheme.pillBorder
    }

    Rectangle {
        anchors {
            left: parent.left
            leftMargin: 8
            verticalCenter: parent.verticalCenter
        }
        width: 56
        height: 56
        radius: 8
        color: KM.KrystalPanelTheme.hover

        Text {
            anchors.centerIn: parent
            text: "♫"
            color: KM.KrystalPanelTheme.subtext
            font.pixelSize: 22
        }
    }

    Column {
        anchors {
            left: parent.left
            leftMargin: 76
            right: controls.left
            rightMargin: 12
            verticalCenter: parent.verticalCenter
        }
        spacing: 4

        Text {
            text: "No media playing"
            color: KM.KrystalPanelTheme.text
            font.pixelSize: 11
            font.weight: Font.DemiBold
        }

        Text {
            text: "MPRIS controls will appear here"
            color: KM.KrystalPanelTheme.dim
            font.pixelSize: 9
        }

        Rectangle {
            width: parent.width
            height: 3
            radius: 1.5
            color: KM.KrystalPanelTheme.pillBorder
        }
    }

    Row {
        id: controls
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        spacing: 6

        Repeater {
            model: ["⏮", "⏸", "⏭"]

            Rectangle {
                required property string modelData
                width: 28
                height: 28
                radius: 14
                color: KM.KrystalPanelTheme.hover

                Text {
                    anchors.centerIn: parent
                    text: modelData
                    color: KM.KrystalPanelTheme.subtext
                    font.pixelSize: 13
                }
            }
        }
    }
}
