// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Ten numbered workspace buttons for the top panel. One marker slides between
// cells with the same motion curve as cyan1de's workspace switcher.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common as KM

Item {
    id: root

    property int current: 1
    property int workspaceCount: KM.KrystalPanelTheme.workspaceCount
    readonly property int cellSize: 26
    readonly property int cellSpacing: 2
    readonly property int step: cellSize + cellSpacing

    implicitWidth: workspaceCount * cellSize
        + (workspaceCount - 1) * cellSpacing
    implicitHeight: cellSize

    readonly property int focusedIndex: current - 1

    Component.onCompleted: ensureProcess.exec(["krystalos-workspaces", "ensure",
        String(root.workspaceCount)])
    onWorkspaceCountChanged: ensureProcess.exec(["krystalos-workspaces",
        "ensure", String(root.workspaceCount)])

    Process {
        id: ensureProcess
        stderr: SplitParser { onRead: data => {} }
    }

    Process {
        id: switchProcess
        stderr: SplitParser { onRead: data => {} }
    }

    Process {
        id: listProcess
        running: true
        command: [
            "bash", "-c",
            "while :; do krystalos-workspaces list; sleep 1; done"
        ]
        stdout: SplitParser {
            onRead: data => {
                try {
                    const value = JSON.parse(data);
                    if (value && value.current)
                        root.current = Number(value.current);
                } catch (e) {}
            }
        }
    }

    Rectangle {
        x: root.focusedIndex >= 0
            ? root.focusedIndex * root.step + 1 : 0
        y: 2
        width: root.cellSize - 2
        height: root.cellSize - 4
        radius: KM.KrystalPanelTheme.controlRadius
        color: KM.KrystalPanelTheme.active
        border {
            width: 1
            color: KM.KrystalPanelTheme.pillBorder
        }
        opacity: root.focusedIndex >= 0 ? 1 : 0
        scale: 1.06
        visible: opacity > 0

        Behavior on x {
            NumberAnimation {
                duration: KM.KrystalPanelTheme.motionBase
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation { duration: KM.KrystalPanelTheme.motionFast }
        }
    }

    Row {
        anchors.fill: parent
        spacing: root.cellSpacing

        Repeater {
            model: root.workspaceCount

            Item {
                id: button
                required property int index

                readonly property int workspace: index + 1
                readonly property bool selected: root.current === workspace

                width: root.cellSize
                height: root.cellSize

                Rectangle {
                    anchors.centerIn: parent
                    width: root.cellSize - 2
                    height: root.cellSize - 4
                    radius: KM.KrystalPanelTheme.controlRadius
                    color: !button.selected && hover.containsMouse
                        ? KM.KrystalPanelTheme.hover : "transparent"
                    scale: !button.selected && hover.containsMouse ? 1.03 : 1

                    Behavior on color {
                        ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: KM.KrystalPanelTheme.motionFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    text: button.workspace
                    color: KM.KrystalPanelTheme.text
                    font.pixelSize: KM.KrystalPanelTheme.fontSize
                    font.weight: button.selected ? Font.DemiBold : Font.Normal

                    Behavior on color {
                        ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
                    }
                }

                MouseArea {
                    id: hover
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: switchProcess.exec(["krystalos-workspaces", "switch",
                        String(button.workspace)])
                }
            }
        }
    }
}
