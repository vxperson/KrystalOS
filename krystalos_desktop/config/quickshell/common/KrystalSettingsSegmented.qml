// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Compact segmented control used by the Appearance tabs, wallpaper target and
// scaling row. Styled like the cyan1de settings sections.
import QtQuick
import qs.common as KM

Item {
    id: root

    property var options: []       // [{ label: "Style", value: "style" }, ...]
    property string value: ""
    property color baseColor: KM.Palette.controlHover

    signal selected(string value)

    implicitWidth: row.implicitWidth
    implicitHeight: 30

    Row {
        id: row
        spacing: 4

        Repeater {
            model: root.options

            Rectangle {
                id: segment
                required property int index
                readonly property var option: root.options[index] || ({})

                width: Math.max(48, label.implicitWidth + 24)
                height: 30
                radius: KM.KrystalPanelTheme.controlRadius
                color: root.value === segment.option.value
                    ? (mouse.containsMouse ? Qt.lighter(KM.Palette.accent, 1.08)
                                           : KM.Palette.accent)
                    : (mouse.containsMouse ? KM.Palette.controlPressed : root.baseColor)
                border {
                    width: 1
                    color: root.value === segment.option.value
                        ? KM.Palette.accent : KM.Palette.pillBorder
                }

                Behavior on color {
                    ColorAnimation { duration: KM.Metrics.animationMs }
                }

                Text {
                    id: label
                    anchors.centerIn: parent
                    text: segment.option.label || ""
                    color: root.value === segment.option.value
                        ? KM.Palette.surface : KM.Palette.foreground
                    font.pixelSize: 11
                    font.weight: root.value === segment.option.value
                        ? Font.DemiBold : Font.Normal
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.selected(segment.option.value)
                }
            }
        }
    }
}
