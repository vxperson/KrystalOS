// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Small action button used for wallpaper apply/reset and settings reset.
import QtQuick
import qs.common as KM

Rectangle {
    id: root

    property string label: ""
    property bool destructive: false
    signal clicked()

    implicitWidth: textItem.implicitWidth + 22
    implicitHeight: 28
    radius: 8
    color: mouse.containsMouse
        ? (root.destructive ? "#33e78a8a" : KM.Palette.controlHover)
        : KM.Palette.controlHover
    border {
        width: 1
        color: root.destructive ? "#e78a8a" : KM.Palette.pillBorder
    }

    Text {
        id: textItem
        anchors.centerIn: parent
        text: root.label
        color: root.destructive ? "#e78a8a" : KM.Palette.foreground
        font.pixelSize: 10
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
