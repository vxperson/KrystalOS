// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// OpenFlow Liquid Glass Android Dock
// Displays installed Android apps from a USB-connected phone in floating frosted glass.
// Clicking an icon launches that app in an independent resizable window in Desktop Mode.

import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQml
import QtQuick
import QtQuick.Layouts
import qs.common as OF

PanelWindow {
    id: root
    property var modelData
    screen: modelData

    anchors {
        bottom: true
        horizontalCenter: true
    }

    margins {
        bottom: OF.Metrics.spaceMd
    }

    // Dock geometry
    implicitHeight: 72
    implicitWidth: Math.max(280, dockRow.implicitWidth + (OF.Metrics.spaceMd * 2))

    surfaceFormat.opaque: false
    color: "transparent"

    // Real Wayland Liquid Glass background blur (matches KWin effect)
    BackgroundEffect.blurRegion: Region {
        item: dockItem
        radius: dockItem.radius
    }

    // App list and phone state model
    property var appsList: []
    property var deviceStatus: ({
        connected: false,
        model: "No Phone Connected",
        battery: 0,
        charging: false
    })

    // Process to communicate with openflow-android daemon
    Process {
        id: statusProcess
        command: ["openflow-android", "status"]
        stdout: SplitParser {
            onRead: data => {
                // Parse status output
                if (data.includes("Device:")) {
                    root.deviceStatus.connected = true;
                }
            }
        }
    }

    Process {
        id: listAppsProcess
        command: ["openflow-android", "list"]
        stdout: StringParser {
            onRead: data => {
                let lines = data.split("\n");
                let parsed = [];
                for (let i = 0; i < lines.length; i++) {
                    let l = lines[i].trim();
                    if (l.startsWith("[RUNNING]") || l.startsWith("         ") || (l.length > 0 && !l.startsWith("Installed") && !l.startsWith("==="))) {
                        let isRunning = l.startsWith("[RUNNING]");
                        let clean = l.replace("[RUNNING]", "").trim();
                        // Format: Label (package.name)
                        let openParen = clean.lastIndexOf("(");
                        let closeParen = clean.lastIndexOf(")");
                        if (openParen !== -1 && closeParen !== -1) {
                            let label = clean.substring(0, openParen).trim();
                            let pkg = clean.substring(openParen + 1, closeParen).trim();
                            parsed.push({
                                label: label,
                                package_name: pkg,
                                is_running: isRunning,
                                icon_path: `/tmp/openflow/android/icons/${pkg}.png`
                            });
                        }
                    }
                }
                if (parsed.length > 0) {
                    root.appsList = parsed;
                    root.deviceStatus.connected = true;
                }
            }
        }
    }

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            listAppsProcess.running = true;
        }
    }

    function launchApp(pkg, label, mode) {
        let launchProc = Qt.createQmlObject(`
            import Quickshell.Io;
            Process {
                command: ["openflow-android", "launch", "${pkg}", "--label", "${label}", "--mode", "${mode}"];
                running: true;
            }
        `, root);
        // Refresh list after 1s
        refreshTimer.restart();
    }

    Timer {
        id: refreshTimer
        interval: 1000
        onTriggered: listAppsProcess.running = true
    }

    // Dock Frame (Liquid Glass Pill)
    Rectangle {
        id: dockItem
        anchors.fill: parent
        radius: OF.Metrics.radius * 1.5

        // Translucent liquid glass tint matching OpenFlow Palette
        color: OF.Environment.glass ? OF.Palette.titleBarTint : OF.Palette.surface
        border {
            width: 1
            color: OF.Palette.border
        }

        // Inner soft highlight edge
        Rectangle {
            anchors.fill: parent
            radius: parent.radius
            color: "transparent"
            border {
                width: 1
                color: "#1fffffff"
            }
        }

        RowLayout {
            id: dockRow
            anchors.centerIn: parent
            spacing: OF.Metrics.spaceSm

            // Phone Status Badge
            Rectangle {
                Layout.preferredWidth: 44
                Layout.preferredHeight: 44
                radius: OF.Metrics.radius
                color: root.deviceStatus.connected ? "#1f6ea8fe" : OF.Palette.controlHover
                border.width: 1
                border.color: root.deviceStatus.connected ? OF.Palette.accent : OF.Palette.border

                Text {
                    anchors.centerIn: parent
                    text: root.deviceStatus.connected ? "📱" : "🔌"
                    font.pixelSize: 20
                }

                ToolTip {
                    visible: statusHover.hovered
                    text: root.deviceStatus.connected ? "Android Smartphone (USB Connected)" : "Connect Android Smartphone via USB"
                }

                HoverHandler {
                    id: statusHover
                }
            }

            // Separator line
            Rectangle {
                Layout.preferredWidth: 1
                Layout.preferredHeight: 32
                color: OF.Palette.border
            }

            // Empty state placeholder
            Text {
                visible: root.appsList.length === 0
                text: "Plug in phone with USB Debugging enabled"
                color: OF.Palette.foreground
                opacity: 0.6
                font.pixelSize: 12
                Layout.alignment: Qt.AlignVCenter
                Layout.leftMargin: OF.Metrics.spaceSm
                Layout.rightMargin: OF.Metrics.spaceSm
            }

            // App Icons Repeater
            Repeater {
                model: root.appsList

                delegate: Item {
                    id: appItem
                    Layout.preferredWidth: 48
                    Layout.preferredHeight: 48

                    property bool hovered: itemHover.hovered
                    property bool running: modelData.is_running

                    // Magnification scale animation (macOS-style dock hover)
                    scale: hovered ? 1.25 : 1.0
                    z: hovered ? 10 : 1
                    Behavior on scale {
                        NumberAnimation { duration: 120; easing.type: Easing.OutQuad }
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: OF.Metrics.radius
                        color: appItem.hovered ? OF.Palette.controlHover : "transparent"

                        // App Icon (cached from phone or fallback)
                        Image {
                            id: iconImg
                            anchors.centerIn: parent
                            width: 36
                            height: 36
                            source: modelData.icon_path ? `file://${modelData.icon_path}` : ""
                            fillMode: Image.PreserveAspectFit

                            // Fallback letter if icon file is still loading
                            Text {
                                anchors.centerIn: parent
                                visible: iconImg.status !== Image.Ready
                                text: modelData.label ? modelData.label.charAt(0) : "A"
                                font {
                                    pixelSize: 18
                                    bold: true
                                }
                                color: OF.Palette.accent
                            }
                        }

                        // Running indicator dot under the app
                        Rectangle {
                            visible: appItem.running
                            anchors.bottom: parent.bottom
                            anchors.bottomMargin: 2
                            anchors.horizontalCenter: parent.horizontalCenter
                            width: 5
                            height: 5
                            radius: 2.5
                            color: OF.Palette.accent
                        }
                    }

                    // Hover tooltip
                    ToolTip {
                        visible: appItem.hovered
                        text: `${modelData.label} (Desktop Mode)`
                    }

                    HoverHandler {
                        id: itemHover
                    }

                    TapHandler {
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        onTapped: (eventPoint, button) => {
                            if (button === Qt.LeftButton) {
                                // Default: Launch in resizable Desktop Mode
                                root.launchApp(modelData.package_name, modelData.label, "desktop");
                            } else if (button === Qt.RightButton) {
                                // Right-click: Launch in Gaming / WASD Mode
                                root.launchApp(modelData.package_name, modelData.label, "gaming");
                            }
                        }
                    }
                }
            }
        }
    }
}
