// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Card used to group settings rows.
import QtQuick
import qs.common as KM

Rectangle {
    id: root

    property string title: ""
    property string subtitle: ""
    default property alias content: column.data

    width: parent ? parent.width : 0
    implicitHeight: column.implicitHeight + 28
    radius: 12
    color: KM.Palette.controlHover
    border {
        width: 1
        color: KM.Palette.pillBorder
    }

    Column {
        id: column
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            margins: 14
        }
        spacing: 9

        Text {
            text: root.title.toUpperCase()
            color: KM.Palette.foreground
            opacity: 0.6
            font.pixelSize: 10
            font.weight: Font.DemiBold
            visible: text.length > 0
        }

        Text {
            width: parent.width
            text: root.subtitle
            color: KM.Palette.foreground
            opacity: 0.45
            font.pixelSize: 9
            wrapMode: Text.Wrap
            visible: text.length > 0
        }
    }
}
