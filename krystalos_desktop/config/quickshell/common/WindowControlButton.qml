// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// One window control. Icons are drawn with primitives so they stay crisp at
// any scale and do not depend on a particular icon font being installed.
import QtQuick
import qs.common as KM

Item {
    id: root

    // close | minimize | maximize
    property string kind: "close"
    property bool maximized: false
    property color foreground: KM.Palette.foreground

    signal clicked()

    implicitWidth: 26
    implicitHeight: 26

    readonly property bool hovered: mouse.containsMouse
    readonly property color iconColor:
        kind === "close" && hovered ? "#ffffff" : foreground

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: {
            if (!mouse.containsMouse) return "transparent";
            if (kind === "close") return KM.Palette.dangerHover;
            return mouse.pressed ? KM.Palette.controlPressed : KM.Palette.controlHover;
        }

        Behavior on color {
            ColorAnimation { duration: 90 }
        }
    }

    Item {
        anchors.centerIn: parent
        width: 12
        height: 12

        // Close: two crossed strokes.
        Rectangle {
            visible: root.kind === "close"
            width: 11
            height: 1.5
            radius: 0.75
            color: root.iconColor
            anchors.centerIn: parent
            rotation: 45
        }
        Rectangle {
            visible: root.kind === "close"
            width: 11
            height: 1.5
            radius: 0.75
            color: root.iconColor
            anchors.centerIn: parent
            rotation: -45
        }

        // Maximize: a square. When already maximized, show a restore glyph.
        Rectangle {
            visible: root.kind === "maximize" && !root.maximized
            width: 10
            height: 10
            radius: 2
            color: "transparent"
            border.width: 1.4
            border.color: root.iconColor
            anchors.centerIn: parent
        }
        Rectangle {
            visible: root.kind === "maximize" && root.maximized
            x: 0
            y: 3
            width: 8
            height: 8
            radius: 1.5
            color: "transparent"
            border.width: 1.3
            border.color: root.iconColor
        }
        Rectangle {
            visible: root.kind === "maximize" && root.maximized
            x: 3
            y: 0
            width: 8
            height: 8
            radius: 1.5
            color: "transparent"
            border.width: 1.3
            border.color: root.iconColor
        }

        // Minimize: an underscore.
        Rectangle {
            visible: root.kind === "minimize"
            width: 10
            height: 1.5
            radius: 0.75
            color: root.iconColor
            anchors.centerIn: parent
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
