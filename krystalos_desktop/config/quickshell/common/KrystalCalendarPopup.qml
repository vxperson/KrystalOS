// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Calendar popup designed after cyan1de: a large clock header, a month grid,
// a notification column and a media footer. Each block is its own component so
// the Settings app can later replace or reorder them.
import QtQuick
import qs.common as KM

Item {
    id: root

    property date now: new Date()

    width: KM.KrystalPanelTheme.calendarWidth
    height: KM.KrystalPanelTheme.calendarHeight

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Column {
        anchors {
            fill: parent
            margins: 18
        }
        spacing: 12

        Column {
            width: parent.width
            spacing: 0

            Text {
                text: Qt.formatDateTime(root.now, KM.KrystalPanelTheme.calendarClockFormat)
                color: KM.KrystalPanelTheme.text
                font.pixelSize: 40
                font.weight: Font.Light
            }

            Text {
                text: Qt.formatDateTime(root.now, KM.KrystalPanelTheme.calendarDateFormat)
                color: KM.KrystalPanelTheme.subtext
                font.pixelSize: 11
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: KM.KrystalPanelTheme.pillBorder
        }

        Row {
            width: parent.width
            height: 300
            spacing: 14

            KM.KrystalPanelCalendarGrid {
                id: grid
                width: 306
                now: root.now
            }

            Rectangle {
                width: 1
                height: parent.height
                visible: KM.KrystalPanelTheme.showCalendarNotifications
                color: KM.KrystalPanelTheme.pillBorder
            }

            KM.KrystalPanelNotifications {
                width: 280
                height: 300
                visible: KM.KrystalPanelTheme.showCalendarNotifications
            }
        }

        KM.KrystalPanelMedia {
            width: parent.width
            height: 76
            visible: KM.KrystalPanelTheme.showCalendarMedia
        }
    }

    Component.onCompleted: grid.resetMonth()
}
