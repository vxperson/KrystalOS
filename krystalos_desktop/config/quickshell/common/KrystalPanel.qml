// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Top panel layout: launcher and workspaces on the left, clock in the middle,
// tray and status monitor on the right. Design tokens live in
// KrystalPanelTheme so the future Settings app can replace them.
import QtQuick
import qs.common as KM

Rectangle {
    id: root

    property date now: new Date()

    color: KM.KrystalPanelTheme.panelFill

    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        height: 1
        visible: KM.KrystalPanelTheme.edge === "bottom"
        color: KM.KrystalPanelTheme.pillBorder
    }

    Rectangle {
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
        }
        height: 1
        visible: KM.KrystalPanelTheme.edge !== "bottom"
        color: KM.KrystalPanelTheme.pillBorder
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Row {
        anchors {
            left: parent.left
            leftMargin: KM.KrystalPanelTheme.sideMargin
            verticalCenter: parent.verticalCenter
        }
        spacing: 4

        Rectangle {
            id: launcher
            visible: KM.KrystalPanelTheme.showLauncher
            width: 30
            height: KM.KrystalPanelTheme.pillHeight
            radius: KM.KrystalPanelTheme.controlRadius
            color: launcherMouse.containsMouse
                ? KM.KrystalPanelTheme.hover : KM.KrystalPanelTheme.pill
            border {
                width: 1
                color: KM.KrystalPanelTheme.pillBorder
            }
            Behavior on color {
                ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
            }

            KM.DockIcon {
                anchors.centerIn: parent
                kind: "start"
                size: KM.KrystalPanelTheme.iconSize
                iconColor: KM.KrystalPanelTheme.text
            }

            MouseArea {
                id: launcherMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: KM.KrystalDockState.toggle("start")
            }
        }

        Rectangle {
            visible: KM.KrystalPanelTheme.showWorkspaces
            width: workspaces.implicitWidth + KM.Metrics.spaceSm
            height: KM.KrystalPanelTheme.pillHeight
            radius: KM.KrystalPanelTheme.controlRadius
            color: KM.KrystalPanelTheme.pill
            border {
                width: 1
                color: KM.KrystalPanelTheme.pillBorder
            }

            KM.KrystalPanelWorkspaces {
                id: workspaces
                anchors.centerIn: parent
            }
        }
    }

    Rectangle {
        id: calendarButton
        visible: KM.KrystalPanelTheme.showCalendar
        anchors.centerIn: parent
        width: calendarLabel.implicitWidth + KM.Metrics.spaceMd * 2
        height: KM.KrystalPanelTheme.pillHeight
        radius: KM.KrystalPanelTheme.controlRadius
        color: calendarMouse.containsMouse
            ? KM.KrystalPanelTheme.hover : KM.KrystalPanelTheme.pill
        border {
            width: 1
            color: KM.KrystalDockState.panelPopup === "calendar"
                ? KM.KrystalPanelTheme.accent : KM.KrystalPanelTheme.pillBorder
        }
        Behavior on color {
            ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
        }

        Text {
            id: calendarLabel
            anchors.centerIn: parent
            text: Qt.formatDateTime(root.now,
                KM.KrystalPanelTheme.panelClockFormat)
            color: KM.KrystalPanelTheme.text
            font.pixelSize: KM.KrystalPanelTheme.fontSize
            font.weight: Font.DemiBold
        }

        MouseArea {
            id: calendarMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: KM.KrystalDockState.togglePanelPopup("calendar")
        }
    }

    Row {
        anchors {
            right: parent.right
            rightMargin: KM.KrystalPanelTheme.sideMargin
            verticalCenter: parent.verticalCenter
        }
        spacing: 4

        KM.KrystalPanelTray {}
        KM.KrystalPanelStatus {
            visible: KM.KrystalPanelTheme.showStatus
        }
    }
}
