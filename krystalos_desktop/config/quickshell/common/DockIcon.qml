// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Small vector fallback icons for shell controls and file types. KrystalIcon
// renders the bundled PNG artwork first; these glyphs remain only for icons the
// user has not supplied. Installed applications use AppIcon.qml, which prefers
// bundled KrystalOS artwork, then the real desktop-entry icon.
import QtQuick
import qs.common as KM

Item {
    id: root

    property string kind: "start"
    property color iconColor: KM.Palette.foreground
    property real size: 24

    width: size
    height: size

    Rectangle {
        visible: root.kind === "start"
        anchors.centerIn: parent
        width: root.size * 0.86
        height: width
        color: "transparent"

        Grid {
            anchors.centerIn: parent
            columns: 2
            rows: 2
            spacing: root.size * 0.1

            Repeater {
                model: 4
                Rectangle {
                    width: root.size * 0.34
                    height: width
                    radius: width * 0.22
                    color: root.iconColor
                }
            }
        }
    }

    Item {
        visible: root.kind === "search"
        anchors.centerIn: parent
        width: root.size
        height: root.size

        Rectangle {
            anchors {
                horizontalCenter: parent.horizontalCenter
                top: parent.top
                topMargin: root.size * 0.08
            }
            width: root.size * 0.58
            height: width
            radius: width / 2
            color: "transparent"
            border {
                width: Math.max(1.5, root.size * 0.09)
                color: root.iconColor
            }
        }

        Rectangle {
            width: root.size * 0.1
            height: root.size * 0.34
            radius: width / 2
            color: root.iconColor
            transformOrigin: Item.Center
            rotation: -45
            x: root.size * 0.58
            y: root.size * 0.58
        }
    }

    Grid {
        visible: root.kind === "dashboard"
        anchors.centerIn: parent
        columns: 2
        rows: 2
        spacing: root.size * 0.12

        Repeater {
            model: 4
            Rectangle {
                width: root.size * 0.36
                height: width
                radius: width * 0.24
                color: root.iconColor
                opacity: index === 0 ? 1 : 0.72
            }
        }
    }

    Rectangle {
        visible: root.kind === "terminal" || root.kind === "calculator"
            || root.kind === "viewer" || root.kind === "application"
        anchors.centerIn: parent
        width: root.size * 0.82
        height: root.size * 0.82
        radius: root.size * 0.16
        color: root.iconColor
        opacity: 0.16
        border {
            width: 1
            color: root.iconColor
        }

        Text {
            anchors.centerIn: parent
            text: root.kind === "terminal" ? ">_"
                : root.kind === "calculator" ? "="
                : root.kind === "viewer" ? "▣" : "▦"
            color: root.iconColor
            font {
                pixelSize: root.size * 0.44
                bold: true
            }
        }
    }

    Rectangle {
        visible: root.kind === "files" || root.kind === "doc"
        anchors.centerIn: parent
        width: root.size * 0.82
        height: root.size * 0.68
        radius: root.size * 0.1
        color: root.iconColor
        opacity: 0.16
        border {
            width: 1
            color: root.iconColor
        }

        Text {
            anchors.centerIn: parent
            text: "▤"
            color: root.iconColor
            font.pixelSize: root.size * 0.46
        }
    }

    Item {
        visible: root.kind === "power" || root.kind === "restart"
            || root.kind === "sleep" || root.kind === "lock"
            || root.kind === "user" || root.kind === "chevron"
        anchors.centerIn: parent
        width: root.size
        height: root.size

        Text {
            anchors.centerIn: parent
            text: root.kind === "power" ? "⏻"
                : root.kind === "restart" ? "⟳"
                : root.kind === "sleep" ? "☾"
                : root.kind === "lock" ? "◉"
                : root.kind === "user" ? "●" : "›"
            color: root.iconColor
            font.pixelSize: root.size * 0.72
        }
    }

    Rectangle {
        visible: root.kind === "picture"
        anchors.centerIn: parent
        width: root.size * 0.86
        height: root.size * 0.7
        radius: root.size * 0.1
        color: "transparent"
        border {
            width: 1.5
            color: root.iconColor
        }

        Text {
            anchors.centerIn: parent
            text: "△"
            color: root.iconColor
            font.pixelSize: root.size * 0.5
        }
    }
}
