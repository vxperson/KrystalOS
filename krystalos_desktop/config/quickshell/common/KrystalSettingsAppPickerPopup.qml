// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Drop-down list for KrystalSettingsAppPicker.
import QtQuick
import Quickshell
import qs.common as KM

PopupWindow {
    id: root

    property var anchorItem: null
    property var choices: []
    property string current: ""
    property bool open: false

    signal picked(string id)

    width: 320
    height: Math.min(360, 8 + Math.max(1, choices.length) * 30)
    visible: root.open
    color: "transparent"
    surfaceFormat.opaque: false
    grabFocus: true

    anchor.item: root.anchorItem
    anchor.rect.x: root.anchorItem ? root.anchorItem.width - root.width : 0
    anchor.rect.y: root.anchorItem ? root.anchorItem.height + 4 : 0

    onClosed: root.open = false

    function openFor(anchor, list, currentId) {
        root.anchorItem = anchor;
        root.choices = list || [];
        root.current = currentId || "";
        root.open = true;
        root.anchor.updateAnchor();
    }

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: KM.Palette.glass
            ? (KM.KrystalTheme.light ? "#f0ffffff" : "#f011141b")
            : KM.Palette.surface
        border {
            width: 1
            color: KM.Palette.pillBorder
        }

        ListView {
            id: list
            anchors {
                fill: parent
                margins: 4
            }
            clip: true
            model: root.choices
            spacing: 1

            delegate: Rectangle {
                required property int index
                readonly property var appChoice: root.choices[index] || ({})
                width: ListView.view.width
                height: 30
                radius: 7
                color: root.current === appChoice.id
                    ? KM.Palette.accent
                    : (mouse.containsMouse ? KM.Palette.controlHover : "transparent")

                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 9
                        right: parent.right
                        rightMargin: 9
                        verticalCenter: parent.verticalCenter
                    }
                    text: appChoice.name
                    color: root.current === appChoice.id
                        ? KM.Palette.surface : KM.Palette.foreground
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        root.picked(appChoice.id);
                        root.open = false;
                    }
                }
            }
        }
    }
}
