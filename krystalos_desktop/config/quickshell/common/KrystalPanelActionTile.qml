// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Small square action button used by the quick-actions popup footer.
import QtQuick
import qs.common as KM

Rectangle {
    id: root

    property string glyph: ""
    property string label: ""
    signal activated()

    implicitHeight: 72
    radius: 12
    color: KM.KrystalPanelTheme.hover
    opacity: mouse.containsMouse ? 1 : 0.72
    scale: mouse.containsMouse ? 1.03 : 1
    border {
        width: 1
        color: mouse.containsMouse ? KM.KrystalPanelTheme.accent : KM.KrystalPanelTheme.pillBorder
    }

    Behavior on color {
        ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
    }
    Behavior on opacity {
        NumberAnimation { duration: KM.KrystalPanelTheme.motionFast }
    }
    Behavior on scale {
        NumberAnimation {
            duration: KM.KrystalPanelTheme.motionFast
            easing.type: Easing.OutCubic
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 3

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.glyph
            color: KM.KrystalPanelTheme.text
            font.pixelSize: 18
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            color: KM.KrystalPanelTheme.text
            opacity: 0.8
            font.pixelSize: 9
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
