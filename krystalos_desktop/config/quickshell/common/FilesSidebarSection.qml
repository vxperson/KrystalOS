// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// A rounded,tinted sidebar group. In Normal Mode the whole explorer is
// blurred, so this tint and border read as their own glass pill, matching the
// titlebar controls.
import QtQuick
import qs.common as KM

Rectangle {
    id: section

    property string heading: ""
    property var items: []
    property var explorer: null

    // The two sidebar pills are stretchable: their parent anchors define the
    // final width and height so they always fill the whole left column.
    implicitWidth: 168
    implicitHeight: sectionColumn.implicitHeight + KM.Metrics.spaceSm * 2
    radius: KM.Metrics.radius
    color: KM.Palette.glass ? KM.Palette.pillTint : KM.Palette.surface
    border {
        width: 1
        color: KM.Palette.pillBorder
    }

    Column {
        id: sectionColumn
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: KM.Metrics.spaceSm
            leftMargin: KM.Metrics.spaceSm
            rightMargin: KM.Metrics.spaceSm
        }
        spacing: 2

        Text {
            text: heading
            color: KM.Palette.foreground
            opacity: 0.6
            font {
                pixelSize: 10
                bold: true
            }
        }

        Repeater {
            model: items
            delegate: KM.FilesSideLink {
                explorer: section.explorer
                label: modelData.name
                iconText: modelData.icon
                iconSet: modelData.iconSet || "mimetypes"
                iconName: modelData.iconName || ""
                targetPath: modelData.path
            }
        }
    }
}
