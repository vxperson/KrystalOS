// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Labelled on/off row. The page owns the value binding; the row only emits the
// requested state so the live singleton stays the source of truth.
import QtQuick
import qs.common as KM

Item {
    id: root

    property string label: ""
    property string description: ""
    property bool value: false

    signal toggled(bool value)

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
            right: switchItem.left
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
        id: switchItem
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        width: 38
        height: 22
        radius: 11
        color: root.value ? KM.Palette.accent : KM.Palette.controlHover
        border {
            width: 1
            color: root.value ? KM.Palette.accent : KM.Palette.pillBorder
        }

        Behavior on color {
            ColorAnimation { duration: KM.Metrics.animationMs }
        }

        Rectangle {
            width: 16
            height: 16
            radius: 8
            y: 3
            x: root.value ? parent.width - width - 3 : 3
            color: "#f5f7fa"

            Behavior on x {
                NumberAnimation {
                    duration: KM.Metrics.animationMs
                    easing.type: Easing.OutCubic
                }
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.toggled(!root.value)
        }
    }
}
