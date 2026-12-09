// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// One command row in a KrystalOS right-click menu.
import QtQuick
import qs.common as KM

Item {
    id: action

    property string label: ""
    property string hint: ""
    property bool enabled: true
    property bool accent: false
    property bool selected: false
    signal triggered()
    signal hovered()

    width: parent ? parent.width : 200
    height: 30

    Rectangle {
        anchors.fill: parent
        radius: 6
        color: action.enabled && (actionMouse.containsMouse || action.selected)
            ? KM.Palette.controlHover : "transparent"
    }

    Text {
        id: labelText
        anchors {
            left: parent.left
            leftMargin: KM.Metrics.spaceSm
            right: hintText.left
            rightMargin: KM.Metrics.spaceXs
            verticalCenter: parent.verticalCenter
        }
        text: action.label
        color: action.accent ? KM.Palette.accent : KM.Palette.foreground
        opacity: action.enabled ? 1 : 0.4
        elide: Text.ElideRight
        font.pixelSize: 12
    }

    Text {
        id: hintText
        anchors {
            right: parent.right
            rightMargin: KM.Metrics.spaceSm
            verticalCenter: parent.verticalCenter
        }
        visible: !!action.hint
        text: action.hint
        color: KM.Palette.foreground
        opacity: action.enabled ? 0.5 : 0.2
        font.pixelSize: 10
    }

    MouseArea {
        id: actionMouse
        anchors.fill: parent
        enabled: action.enabled
        hoverEnabled: true
        onEntered: {
            if (action.enabled)
                action.hovered();
        }
        onClicked: action.triggered()
    }
}
