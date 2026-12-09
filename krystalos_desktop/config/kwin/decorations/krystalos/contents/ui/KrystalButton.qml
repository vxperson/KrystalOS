// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
import QtQuick
import org.kde.kwin.decoration

DecorationButton {
    id: button

    property string glyph: "close"
    property color foreground: "#e6edf3"
    property color hoverTint: "#29ffffff"
    property color pressedTint: "#3dffffff"
    property color dangerHover: "#a8342e"
    property color dangerPressed: "#d94a42"

    width: 26
    height: 26

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: {
            if (!button.hovered) return "transparent";
            if (button.glyph === "close") {
                return button.pressed ? button.dangerPressed : button.dangerHover;
            }
            return button.pressed ? button.pressedTint : button.hoverTint;
        }
    }

    Item {
        anchors.centerIn: parent
        width: 12
        height: 12

        Rectangle {
            visible: button.glyph === "close"
            anchors.centerIn: parent
            width: 11
            height: 1.5
            radius: 0.75
            color: button.foreground
            rotation: 45
        }
        Rectangle {
            visible: button.glyph === "close"
            anchors.centerIn: parent
            width: 11
            height: 1.5
            radius: 0.75
            color: button.foreground
            rotation: -45
        }
        Rectangle {
            visible: button.glyph === "maximize"
            anchors.centerIn: parent
            width: 10
            height: 10
            radius: 2
            color: "transparent"
            border.width: 1.4
            border.color: button.foreground
        }
        Rectangle {
            visible: button.glyph === "minimize"
            anchors.centerIn: parent
            width: 10
            height: 1.5
            radius: 0.75
            color: button.foreground
        }
    }
}
