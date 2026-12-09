// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Full-screen macOS Dashboard-style app board: one search field at the top and
// one scrollable grid of installed desktop applications.
import QtQuick
import qs.common as KM

Item {
    id: root

    property alias query: searchInput.text

    readonly property real tileWidth: 160
    readonly property real tileHeight: 150
    readonly property real gridSpacing: KM.Metrics.spaceMd
    readonly property int columns: Math.max(
        2,
        Math.min(5, Math.floor((root.width + gridSpacing) / (tileWidth + gridSpacing)))
    )

    readonly property var apps: {
        const q = root.query.trim().toLowerCase();
        return KM.KrystalAppModel.apps.filter(app =>
            q.length === 0
            || app.name.toLowerCase().includes(q)
            || (app.genericName || "").toLowerCase().includes(q)
            || (app.comment || "").toLowerCase().includes(q)
            || (app.categories || "").toLowerCase().includes(q)
        );
    }

    readonly property real gridHeight: root.apps.length === 0 ? 0
        : Math.ceil(root.apps.length / root.columns) * (root.tileHeight + root.gridSpacing)
            - root.gridSpacing

    Connections {
        target: KM.KrystalDockState
        function onMenuChanged() {
            if (KM.KrystalDockState.menu === "dashboard")
                Qt.callLater(() => searchInput.forceActiveFocus());
        }
    }

    Column {
        anchors {
            fill: parent
            leftMargin: KM.Metrics.spaceLg
            rightMargin: KM.Metrics.spaceLg
            topMargin: KM.Metrics.spaceLg
            bottomMargin: KM.KrystalDockSettings.edge === "bottom"
                ? KM.KrystalDockSettings.edgeMargin + KM.KrystalDockSettings.height
                    + KM.Metrics.spaceMd
                : KM.Metrics.spaceLg
        }
        spacing: KM.Metrics.spaceMd

        Item {
            id: header
            width: parent.width
            height: 64

            Column {
                anchors {
                    left: parent.left
                    verticalCenter: parent.verticalCenter
                }
                spacing: 2

                Text {
                    text: "Dashboard"
                    color: KM.Palette.foreground
                    font {
                        pixelSize: 22
                        bold: true
                    }
                }
                Text {
                    text: "All your installed apps, one grid"
                    color: KM.Palette.foreground
                    opacity: 0.5
                    font.pixelSize: 11
                }
            }

            Rectangle {
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    verticalCenter: parent.verticalCenter
                }
                width: Math.min(460, parent.width - 320)
                height: 44
                radius: 22
                color: KM.Palette.pillTint
                border {
                    width: 1
                    color: KM.Palette.pillBorder
                }

                KM.KrystalIcon {
                    anchors {
                        left: parent.left
                        leftMargin: KM.Metrics.spaceSm
                        verticalCenter: parent.verticalCenter
                    }
                    name: "search"
                    size: 22
                    iconColor: KM.Palette.foreground
                    opacity: 0.6
                }

                TextInput {
                    id: searchInput
                    anchors {
                        left: parent.left
                        leftMargin: KM.Metrics.spaceLg
                        right: parent.right
                        rightMargin: KM.Metrics.spaceLg
                        verticalCenter: parent.verticalCenter
                    }
                    color: KM.Palette.foreground
                    font.pixelSize: 14
                    focus: true
                    selectByMouse: true

                    Keys.onEscapePressed: KM.KrystalDockState.close()
                }

                Text {
                    anchors {
                        left: searchInput.left
                        verticalCenter: searchInput.verticalCenter
                    }
                    text: "Search installed apps"
                    color: KM.Palette.foreground
                    opacity: searchInput.text.length === 0 ? 0.5 : 0
                    font.pixelSize: 14
                }

                Rectangle {
                    anchors {
                        right: parent.right
                        rightMargin: KM.Metrics.spaceXs
                        verticalCenter: parent.verticalCenter
                    }
                    width: 28
                    height: 28
                    radius: 14
                    color: clearMouse.containsMouse
                        ? KM.Palette.controlHover : "transparent"
                    visible: searchInput.text.length > 0

                    Text {
                        anchors.centerIn: parent
                        text: "×"
                        color: KM.Palette.foreground
                        font.pixelSize: 18
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            searchInput.text = "";
                            searchInput.forceActiveFocus();
                        }
                    }
                }
            }

            Rectangle {
                anchors {
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                width: 40
                height: 40
                radius: 20
                color: closeMouse.containsMouse
                    ? KM.Palette.controlHover : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "×"
                    color: KM.Palette.foreground
                    font.pixelSize: 24
                }

                MouseArea {
                    id: closeMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: KM.KrystalDockState.close()
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: KM.Palette.pillBorder
        }

        Flickable {
            id: gridFlickable
            width: parent.width
            height: parent.height - header.height - KM.Metrics.spaceMd * 2 - 1
            clip: true
            contentWidth: width
            contentHeight: Math.max(root.gridHeight, 60)

            Grid {
                anchors {
                    horizontalCenter: parent.horizontalCenter
                    top: parent.top
                }
                columns: root.columns
                spacing: root.gridSpacing

                Repeater {
                    model: root.apps

                    Rectangle {
                        width: root.tileWidth
                        height: root.tileHeight
                        radius: KM.Metrics.radius
                        color: tileMouse.containsMouse
                            ? KM.Palette.controlHover : KM.Palette.pillTint
                        border {
                            width: 1
                            color: KM.Palette.pillBorder
                        }
                        scale: tileMouse.containsMouse ? 1.03 : 1

                        Behavior on scale {
                            NumberAnimation { duration: KM.Metrics.animationMs }
                        }

                        Rectangle {
                            anchors {
                                horizontalCenter: parent.horizontalCenter
                                verticalCenter: parent.verticalCenter
                                verticalCenterOffset: -12
                            }
                            width: 64
                            height: 64
                            radius: 18
                            color: KM.Palette.glass
                                ? KM.Palette.pillTint : KM.Palette.controlHover
                            border {
                                width: 1
                                color: KM.Palette.pillBorder
                            }

                            KM.AppIcon {
                                anchors.centerIn: parent
                                icon: modelData.icon
                                desktopId: modelData.id
                                size: 36
                            }
                        }

                        Column {
                            anchors {
                                left: parent.left
                                right: parent.right
                                bottom: parent.bottom
                                bottomMargin: KM.Metrics.spaceSm
                            }
                            spacing: 2

                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - KM.Metrics.spaceMd
                                text: modelData.name
                                color: KM.Palette.foreground
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                font {
                                    pixelSize: 13
                                    bold: true
                                }
                            }
                            Text {
                                anchors.horizontalCenter: parent.horizontalCenter
                                width: parent.width - KM.Metrics.spaceMd
                                text: modelData.genericName || ""
                                color: KM.Palette.foreground
                                opacity: 0.5
                                horizontalAlignment: Text.AlignHCenter
                                elide: Text.ElideRight
                                font.pixelSize: 10
                                visible: text.length > 0
                            }
                        }

                        MouseArea {
                            id: tileMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                KM.KrystalAppModel.launch(modelData);
                                KM.KrystalDockState.close();
                            }
                        }
                    }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: root.apps.length === 0
                text: KM.KrystalAppModel.ready
                    ? "No installed applications found" : "Scanning installed applications…"
                color: KM.Palette.foreground
                opacity: 0.5
                font.pixelSize: 14
            }
        }
    }
}
