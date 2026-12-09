// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Quick-actions design placeholder. Network, Bluetooth, dark mode and focus
// toggle locally; sliders and footer actions are previews until the real
// backends are wired.
import QtQuick
import qs.common as KM

Item {
    id: root

    width: 336
    height: 356

    property bool networkOn: true
    property bool bluetoothOn: false
    property bool darkMode: false
    property bool focusMode: false
    readonly property var footerActions: [
        { glyph: "⛶", label: "Screenshot" },
        { glyph: "⚙", label: "Settings" },
        { glyph: "◉", label: "Lock" },
        { glyph: "⏻", label: "Power" }
    ]

    Column {
        anchors.fill: parent
        spacing: KM.Metrics.spaceSm

        // Top block: a 2x2 Network/Bluetooth box on the left and two 2x1
        // toggles on the right.
        Row {
            width: parent.width
            height: 160
            spacing: KM.Metrics.spaceSm

            Rectangle {
                width: 160
                height: 160
                radius: 14
                color: KM.KrystalPanelTheme.hover
                border {
                    width: 1
                    color: KM.KrystalPanelTheme.pillBorder
                }

                Column {
                    anchors {
                        fill: parent
                        margins: 6
                    }
                    spacing: 6

                    Rectangle {
                        width: parent.width
                        height: 71
                        radius: 10
                        color: root.networkOn ? KM.KrystalPanelTheme.accent
                            : KM.KrystalPanelTheme.hover
                        border {
                            width: 1
                            color: root.networkOn ? KM.KrystalPanelTheme.accent
                                : KM.KrystalPanelTheme.pillBorder
                        }

                        Row {
                            anchors {
                                left: parent.left
                                leftMargin: KM.Metrics.spaceSm
                                verticalCenter: parent.verticalCenter
                            }
                            spacing: 8
                            Text {
                                text: "≋"
                                color: root.networkOn ? KM.KrystalPanelTheme.accentInk
                                    : KM.KrystalPanelTheme.text
                                font.pixelSize: 20
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    text: "Network"
                                    color: root.networkOn ? KM.KrystalPanelTheme.accentInk
                                        : KM.KrystalPanelTheme.text
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    text: root.networkOn ? "On" : "Off"
                                    color: root.networkOn ? KM.KrystalPanelTheme.accentInk
                                        : KM.KrystalPanelTheme.text
                                    opacity: 0.7
                                    font.pixelSize: 9
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.networkOn = !root.networkOn
                        }
                    }

                    Rectangle {
                        width: parent.width
                        height: 71
                        radius: 10
                        color: root.bluetoothOn ? KM.KrystalPanelTheme.accent
                            : KM.KrystalPanelTheme.hover
                        border {
                            width: 1
                            color: root.bluetoothOn ? KM.KrystalPanelTheme.accent
                                : KM.KrystalPanelTheme.pillBorder
                        }

                        Row {
                            anchors {
                                left: parent.left
                                leftMargin: KM.Metrics.spaceSm
                                verticalCenter: parent.verticalCenter
                            }
                            spacing: 8
                            Text {
                                text: "ᛒ"
                                color: root.bluetoothOn ? KM.KrystalPanelTheme.accentInk
                                    : KM.KrystalPanelTheme.text
                                font.pixelSize: 20
                            }
                            Column {
                                anchors.verticalCenter: parent.verticalCenter
                                Text {
                                    text: "Bluetooth"
                                    color: root.bluetoothOn ? KM.KrystalPanelTheme.accentInk
                                        : KM.KrystalPanelTheme.text
                                    font.pixelSize: 10
                                    font.weight: Font.DemiBold
                                }
                                Text {
                                    text: root.bluetoothOn ? "On" : "Off"
                                    color: root.bluetoothOn ? KM.KrystalPanelTheme.accentInk
                                        : KM.KrystalPanelTheme.text
                                    opacity: 0.7
                                    font.pixelSize: 9
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.bluetoothOn = !root.bluetoothOn
                        }
                    }
                }
            }

            Column {
                width: parent.width - 160 - KM.Metrics.spaceSm
                height: 160
                spacing: KM.Metrics.spaceSm

                Rectangle {
                    width: parent.width
                    height: 76
                    radius: 12
                    color: root.darkMode ? KM.KrystalPanelTheme.accent
                        : KM.KrystalPanelTheme.hover
                    border {
                        width: 1
                        color: root.darkMode ? KM.KrystalPanelTheme.accent
                            : KM.KrystalPanelTheme.pillBorder
                    }

                    Row {
                        anchors {
                            left: parent.left
                            leftMargin: KM.Metrics.spaceSm
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: 8
                        Text {
                            text: "◐"
                            color: root.darkMode ? KM.KrystalPanelTheme.accentInk
                                : KM.KrystalPanelTheme.text
                            font.pixelSize: 20
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                text: "Dark mode"
                                color: root.darkMode ? KM.KrystalPanelTheme.accentInk
                                    : KM.KrystalPanelTheme.text
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: root.darkMode ? "On" : "Off"
                                color: root.darkMode ? KM.KrystalPanelTheme.accentInk
                                    : KM.KrystalPanelTheme.text
                                opacity: 0.7
                                font.pixelSize: 9
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.darkMode = !root.darkMode
                    }
                }

                Rectangle {
                    width: parent.width
                    height: 76
                    radius: 12
                    color: root.focusMode ? KM.KrystalPanelTheme.accent
                        : KM.KrystalPanelTheme.hover
                    border {
                        width: 1
                        color: root.focusMode ? KM.KrystalPanelTheme.accent
                            : KM.KrystalPanelTheme.pillBorder
                    }

                    Row {
                        anchors {
                            left: parent.left
                            leftMargin: KM.Metrics.spaceSm
                            verticalCenter: parent.verticalCenter
                        }
                        spacing: 8
                        Text {
                            text: "◉"
                            color: root.focusMode ? KM.KrystalPanelTheme.accentInk
                                : KM.KrystalPanelTheme.text
                            font.pixelSize: 20
                        }
                        Column {
                            anchors.verticalCenter: parent.verticalCenter
                            Text {
                                text: "Focus"
                                color: root.focusMode ? KM.KrystalPanelTheme.accentInk
                                    : KM.KrystalPanelTheme.text
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                            }
                            Text {
                                text: "Notifications off"
                                color: root.focusMode ? KM.KrystalPanelTheme.accentInk
                                    : KM.KrystalPanelTheme.text
                                opacity: 0.7
                                font.pixelSize: 9
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.focusMode = !root.focusMode
                    }
                }
            }
        }

        KM.KrystalPanelSlider {
            width: parent.width
            glyph: "◖"
            label: "Volume"
            value: 0.62
        }

        KM.KrystalPanelSlider {
            width: parent.width
            glyph: "☀"
            label: "Brightness"
            value: 0.82
        }

        Row {
            width: parent.width
            height: 72
            spacing: KM.Metrics.spaceSm

            Repeater {
                model: root.footerActions

                KM.KrystalPanelActionTile {
                    required property int index
                    readonly property var action: root.footerActions[index] || ({})
                    width: (parent.width - KM.Metrics.spaceSm * 3) / 4
                    height: 72
                    glyph: action.glyph || ""
                    label: action.label || ""
                    onActivated: {
                        if (action.label === "Settings") {
                            KM.KrystalNativeApps.launch("settings");
                            KM.KrystalDockState.closePanelPopup();
                            return;
                        }
                        console.log("[KrystalOS] quick action "
                            + (action.label || ""));
                        KM.KrystalDockState.closePanelPopup();
                    }
                }
            }
        }
    }
}
