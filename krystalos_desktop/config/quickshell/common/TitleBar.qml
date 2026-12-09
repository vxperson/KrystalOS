// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Reusable title strip. Native KrystalOS windows can place it inside their own
// surface; foreign-window overlays use it with a background and a glass pill.
import QtQuick
import qs.common as KM

Item {
    id: root

    property string title: ""
    property bool maximized: false
    property bool controlsPill: false
    property bool showBackground: false
    property color backgroundColor: KM.Palette.titleBarTint
    property color borderColor: KM.Palette.titleBarBorder
    property color titleColor: KM.Palette.foreground

    signal closeRequested()
    signal minimizeRequested()
    signal maximizeRequested()

    implicitHeight: 36

    // Exposed so the Normal Mode subclass can blur exactly the bar, not the
    // whole surface.
    readonly property alias barItem: backgroundRect

    // Rounded on top, square on the bottom. The bottom few pixels overlap the
    // application window below, so its own rounded top corners are covered and
    // the two surfaces read as one attached window.
    Item {
        id: backgroundRect
        anchors.fill: parent
        visible: root.showBackground

        readonly property real corner: KM.Metrics.radius

        Rectangle {
            anchors.fill: parent
            radius: backgroundRect.corner
            color: root.backgroundColor
            border.width: 1
            border.color: root.borderColor
        }

        // Square off the bottom corners of the rounded rectangle.
        Rectangle {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: backgroundRect.corner + 1
            color: root.backgroundColor
        }
        Rectangle {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: 1
            color: root.borderColor
        }
        Rectangle {
            anchors {
                left: parent.left
                bottom: parent.bottom
            }
            width: 1
            height: backgroundRect.corner + 1
            color: root.borderColor
        }
        Rectangle {
            anchors {
                right: parent.right
                bottom: parent.bottom
            }
            width: 1
            height: backgroundRect.corner + 1
            color: root.borderColor
        }
    }

    Text {
        id: label
        anchors {
            left: parent.left
            leftMargin: KM.Metrics.spaceMd
            right: controls.left
            rightMargin: KM.Metrics.spaceSm
            verticalCenter: parent.verticalCenter
        }
        text: root.title
        color: root.titleColor
        elide: Text.ElideRight
        font {
            pixelSize: 13
            bold: true
        }
    }

    WindowControls {
        id: controls
        anchors {
            right: parent.right
            rightMargin: KM.Metrics.spaceSm
            verticalCenter: parent.verticalCenter
        }
        pill: root.controlsPill
        maximized: root.maximized
        foreground: root.titleColor
        onCloseRequested: root.closeRequested()
        onMinimizeRequested: root.minimizeRequested()
        onMaximizeRequested: root.maximizeRequested()
    }
}
