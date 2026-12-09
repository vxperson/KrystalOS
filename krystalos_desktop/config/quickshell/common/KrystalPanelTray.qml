// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// StatusNotifier items in the panel. Clicking an icon opens its DBusMenu in
// KrystalPanelTrayMenu; items without a menu fall back to Activate.
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import qs.common as KM

Rectangle {
    id: root

    readonly property int itemCount: repeater.count
    visible: KM.KrystalPanelTheme.showTray && itemCount > 0

    implicitWidth: row.implicitWidth + KM.Metrics.spaceSm
    implicitHeight: KM.KrystalPanelTheme.pillHeight
    radius: KM.KrystalPanelTheme.controlRadius
    color: KM.KrystalPanelTheme.pill
    border {
        width: 1
        color: KM.KrystalPanelTheme.pillBorder
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 3

        Repeater {
            id: repeater
            model: SystemTray.items

            Item {
                id: iconItem
                width: 25
                height: 25

                Image {
                    id: trayImage
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    source: modelData && modelData.icon
                        ? modelData.icon : ""
                    sourceSize.width: 18
                    sourceSize.height: 18
                    fillMode: Image.PreserveAspectFit
                    visible: source !== "" && status !== Image.Error
                }

                Rectangle {
                    anchors.centerIn: parent
                    width: 18
                    height: 18
                    radius: 9
                    visible: !trayImage.visible
                    color: KM.KrystalPanelTheme.hover
                    Text {
                        anchors.centerIn: parent
                        text: ((modelData && modelData.title)
                            || "?").slice(0, 1)
                        color: KM.KrystalPanelTheme.text
                        font.pixelSize: 10
                    }
                }

                Rectangle {
                    anchors.fill: parent
                    radius: 7
                    color: mouse.containsMouse
                        ? KM.Palette.controlHover : "transparent"
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                        | Qt.MiddleButton
                    onClicked: event => {
                        if (!modelData)
                            return;
                        if (event.button === Qt.MiddleButton
                                && modelData.secondaryActivate) {
                            modelData.secondaryActivate();
                            return;
                        }
                        trayMenu.show(modelData);
                    }
                }
            }
        }
    }

    KrystalPanelTrayMenu {
        id: trayMenu
    }
}
