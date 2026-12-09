// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Notification column in the calendar popup. The daemon/history backend is not
// present yet, so this keeps the cyan1de layout with a clear empty state.
import QtQuick
import qs.common as KM

Column {
    id: root

    width: 280
    spacing: 8

    Item {
        width: parent.width
        height: 18

        Text {
            anchors {
                left: parent.left
                verticalCenter: parent.verticalCenter
            }
            text: "NOTIFICATIONS"
            color: KM.KrystalPanelTheme.subtext
            font.pixelSize: 10
            font.weight: Font.DemiBold
        }

        Text {
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            text: "0"
            color: KM.KrystalPanelTheme.dim
            font.pixelSize: 10
        }
    }

    Rectangle {
        width: parent.width
        height: 1
        color: KM.KrystalPanelTheme.pillBorder
    }

    Item {
        width: parent.width
        height: 220

        Text {
            anchors.centerIn: parent
            text: "No notifications yet"
            color: KM.KrystalPanelTheme.dim
            font.pixelSize: 11
        }
    }
}
