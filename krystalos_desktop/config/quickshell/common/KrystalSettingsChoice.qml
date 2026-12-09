// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Segmented choice row for small option sets such as panel edge or dock edge.
import QtQuick
import qs.common as KM

Item {
    id: root

    property string label: ""
    property string description: ""
    property var options: []
    property string value: ""

    signal selected(string value)

    implicitHeight: 54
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
            right: choices.left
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

    Row {
        id: choices
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        spacing: 4

        Repeater {
            model: root.options

            Rectangle {
                id: choice
                required property int index
                readonly property var option: root.options[index] || ({})
                width: Math.max(44, textItem.implicitWidth + 16)
                height: 26
                radius: 8
                color: root.value === choice.option.value
                    ? KM.Palette.accent : KM.Palette.controlHover
                border {
                    width: 1
                    color: root.value === choice.option.value
                        ? KM.Palette.accent : KM.Palette.pillBorder
                }

                Text {
                    id: textItem
                    anchors.centerIn: parent
                    text: choice.option.label
                    color: root.value === choice.option.value
                        ? KM.Palette.surface : KM.Palette.foreground
                    font.pixelSize: 10
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(choice.option.value)
                }
            }
        }
    }
}
