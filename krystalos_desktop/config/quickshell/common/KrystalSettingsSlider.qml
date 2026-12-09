// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Labelled numeric slider row for geometry and appearance values.
import QtQuick
import qs.common as KM

Item {
    id: root

    property string label: ""
    property string description: ""
    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property int decimals: 0
    property string suffix: ""

    signal moved(real value)

    implicitHeight: 60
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

    function rounded(v) {
        const stepped = Math.round((v - root.from) / root.step) * root.step
            + root.from;
        return Math.max(root.from, Math.min(root.to, stepped));
    }

    Column {
        anchors {
            left: parent.left
            leftMargin: 10
            right: valueLabel.left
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

    Text {
        id: valueLabel
        anchors {
            right: parent.right
            rightMargin: 10
            verticalCenter: parent.verticalCenter
        }
        text: root.value.toFixed(root.decimals) + root.suffix
        color: KM.Palette.foreground
        opacity: 0.7
        font.pixelSize: 10
    }

    Item {
        id: track
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            leftMargin: 10
            rightMargin: 10
            bottomMargin: 5
        }
        height: 14

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: parent.width
            height: 4
            radius: 2
            color: KM.Palette.pillBorder
        }

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            width: Math.max(0, Math.min(parent.width,
                (root.value - root.from) / (root.to - root.from) * parent.width))
            height: 4
            radius: 2
            color: KM.Palette.accent
        }

        Rectangle {
            x: Math.max(0, Math.min(parent.width - width,
                (root.value - root.from) / (root.to - root.from)
                    * parent.width - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: 12
            height: 12
            radius: 6
            color: "#f5f7fa"
            border {
                width: 1
                color: KM.Palette.pillBorder
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function setFromMouse(x) {
                const ratio = Math.max(0, Math.min(1, x / width));
                root.moved(root.rounded(root.from
                    + ratio * (root.to - root.from)));
            }
            onPressed: mouse => setFromMouse(mouse.x)
            onPositionChanged: mouse => {
                if (pressed)
                    setFromMouse(mouse.x);
            }
        }
    }
}
