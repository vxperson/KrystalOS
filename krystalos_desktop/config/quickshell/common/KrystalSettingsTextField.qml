// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Labelled text field for clock formats, wallpaper paths and accent colours.
import QtQuick
import qs.common as KM

Item {
    id: root

    property string label: ""
    property string description: ""
    property string value: ""
    property string placeholder: ""

    signal committed(string value)

    implicitHeight: 58
    width: parent ? parent.width : 0

    Rectangle {
        anchors.fill: parent
        radius: 8
        color: KM.Palette.glass ? "transparent" : KM.Palette.surface
        border {
            width: 1
            color: KM.Palette.pillBorder
        }
    }

    Column {
        anchors {
            left: parent.left
            leftMargin: 10
            right: field.left
            rightMargin: KM.Metrics.spaceMd
            verticalCenter: parent.verticalCenter
        }
        spacing: 2

        Text {
            text: root.label
            color: KM.Palette.foreground
            font.pixelSize: 12
        }
        Text {
            text: root.description
            color: KM.Palette.foreground
            opacity: 0.55
            font.pixelSize: 9
            visible: text.length > 0
        }
    }

    Rectangle {
        id: field
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        width: 220
        height: 30
        radius: 8
        color: KM.Palette.controlHover
        border {
            width: 1
            color: input.activeFocus ? KM.Palette.accent : KM.Palette.pillBorder
        }

        TextInput {
            id: input
            anchors {
                fill: parent
                leftMargin: 9
                rightMargin: 9
            }
            verticalAlignment: TextInput.AlignVCenter
            color: KM.Palette.foreground
            font.pixelSize: 10
            selectByMouse: true
            text: root.value
            clip: true
            onEditingFinished: {
                if (input.text !== root.value)
                    root.committed(input.text);
            }
        }

        Text {
            anchors {
                left: parent.left
                leftMargin: 9
                verticalCenter: parent.verticalCenter
            }
            text: root.placeholder
            color: KM.Palette.foreground
            opacity: 0.35
            font.pixelSize: 10
            visible: input.text.length === 0
        }
    }
}
