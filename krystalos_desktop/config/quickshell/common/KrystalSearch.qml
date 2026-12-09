// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Windows 11-style Search view. It searches installed desktop applications and
// launches them through KrystalAppModel. Results are one flat list, with no
// separate top-match section that could render the same application twice.
import QtQuick
import qs.common as KM

Item {
    id: root

    // Owned by the launcher: only the visible page may hold keyboard focus.
    property bool active: true

    property alias query: input.text
    property int appliedSearchToken: -1
    property int appliedShortcutToken: 0
    property bool stripShortcutS: false

    function reset() {
        root.query = "";
        root.appliedSearchToken = -1;
        root.stripShortcutS = false;
        shortcutGuard.stop();
    }

    function takeFocus() {
        // Super+S opens Search with the S still in flight. Drop that character
        // whether it landed before or after the field received focus.
        if (root.appliedShortcutToken !== KM.KrystalDockState.searchShortcutToken) {
            root.appliedShortcutToken = KM.KrystalDockState.searchShortcutToken;
            root.stripShortcutS = true;
            shortcutGuard.restart();
            if (input.text === "s" || input.text === "S")
                input.text = "";
            // If Start also saw the shortcut's S, drop the pending copy before
            // the normal handoff below.
            if (KM.KrystalDockState.pendingSearchText === "s"
                    || KM.KrystalDockState.pendingSearchText === "S") {
                root.appliedSearchToken = KM.KrystalDockState.pendingSearchToken;
                KM.KrystalDockState.consumeSearchText();
            }
        }

        // A character typed on Start arrives before this page is visible. Apply
        // it on the first focus handoff so the keystroke is not swallowed by
        // the horizontal slide, then place the cursor after it.
        if (root.appliedSearchToken !== KM.KrystalDockState.pendingSearchToken) {
            root.query = KM.KrystalDockState.pendingSearchText;
            root.appliedSearchToken = KM.KrystalDockState.pendingSearchToken;
            KM.KrystalDockState.consumeSearchText();
            input.cursorPosition = input.text.length;
        }
        input.forceActiveFocus();
    }

    readonly property var results: {
        const q = root.query.trim().toLowerCase();
        return KM.KrystalAppModel.apps.filter(app =>
            q.length === 0
            || app.name.toLowerCase().includes(q)
            || (app.genericName || "").toLowerCase().includes(q)
            || (app.comment || "").toLowerCase().includes(q)
            || (app.categories || "").toLowerCase().includes(q)
        );
    }

    Column {
        anchors {
            fill: parent
            margins: KM.Metrics.spaceLg
        }
        spacing: KM.Metrics.spaceMd

        Rectangle {
            width: parent.width
            height: 48
            radius: 24
            color: KM.Palette.glass ? KM.Palette.pillTint : KM.Palette.surface
            border {
                width: 1
                color: KM.Palette.pillBorder
            }

            Rectangle {
                anchors {
                    left: parent.left
                    leftMargin: KM.Metrics.spaceSm
                    verticalCenter: parent.verticalCenter
                }
                width: 32
                height: 32
                radius: 16
                color: backMouse.containsMouse
                    ? KM.Palette.controlHover : "transparent"

                Text {
                    anchors.centerIn: parent
                    text: "‹"
                    color: KM.Palette.foreground
                    font.pixelSize: 22
                }

                MouseArea {
                    id: backMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: KM.KrystalDockState.open("start")
                }
            }

            TextInput {
                id: input
                anchors {
                    left: parent.left
                    leftMargin: KM.Metrics.spaceLg * 2
                    right: parent.right
                    rightMargin: KM.Metrics.spaceLg
                    verticalCenter: parent.verticalCenter
                }
                color: KM.Palette.foreground
                font.pixelSize: 15
                focus: root.active
                selectByMouse: true
                onTextChanged: {
                    if (!root.stripShortcutS)
                        return;
                    root.stripShortcutS = false;
                    shortcutGuard.stop();
                    if (text === "s" || text === "S") {
                        text = "";
                        cursorPosition = 0;
                    }
                }
            }

            Timer {
                id: shortcutGuard
                interval: 150
                repeat: false
                onTriggered: root.stripShortcutS = false
            }

            Text {
                anchors {
                    left: input.left
                    verticalCenter: input.verticalCenter
                }
                text: "Search installed apps"
                color: KM.Palette.foreground
                opacity: input.text.length === 0 ? 0.5 : 0
                font.pixelSize: 15
            }

            Rectangle {
                anchors {
                    right: parent.right
                    rightMargin: KM.Metrics.spaceSm
                    verticalCenter: parent.verticalCenter
                }
                width: 30
                height: 30
                radius: 15
                color: clearMouse.containsMouse
                    ? KM.Palette.controlHover : "transparent"
                visible: input.text.length > 0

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
                        input.text = "";
                        input.forceActiveFocus();
                    }
                }
            }
        }

        Flickable {
            width: parent.width
            height: parent.height - 48 - KM.Metrics.spaceMd
            clip: true
            contentWidth: width
            contentHeight: resultsColumn.implicitHeight

            Column {
                id: resultsColumn
                width: parent.width
                spacing: KM.Metrics.spaceSm

                Text {
                    width: parent.width
                    text: root.query.length > 0
                        ? `${root.results.length} apps`
                        : "Installed apps"
                    color: KM.Palette.foreground
                    opacity: 0.72
                    font {
                        pixelSize: 12
                        bold: true
                    }
                    visible: root.results.length > 0
                }

                Repeater {
                    model: root.results

                    Item {
                        width: parent.width
                        height: 48

                        KM.KrystalHoverBackplate {
                            anchors.fill: parent
                            radius: 10
                            hovered: resultMouse.containsMouse
                        }

                        Rectangle {
                            anchors {
                                left: parent.left
                                leftMargin: KM.Metrics.spaceSm
                                verticalCenter: parent.verticalCenter
                            }
                            width: 30
                            height: 30
                            radius: 8
                            color: KM.Palette.pillTint

                            KM.AppIcon {
                                anchors.centerIn: parent
                                icon: modelData.icon
                                desktopId: modelData.id
                                size: 16
                            }
                        }

                        Column {
                            anchors {
                                left: parent.left
                                leftMargin: KM.Metrics.spaceLg * 2
                                right: parent.right
                                rightMargin: KM.Metrics.spaceMd
                                verticalCenter: parent.verticalCenter
                            }
                            spacing: 1

                            Text {
                                width: parent.width
                                text: modelData.name
                                color: KM.Palette.foreground
                                font.pixelSize: 12
                                elide: Text.ElideRight
                            }
                            Text {
                                width: parent.width
                                text: modelData.genericName || ""
                                color: KM.Palette.foreground
                                opacity: 0.5
                                font.pixelSize: 10
                                elide: Text.ElideRight
                                visible: text.length > 0
                            }
                        }

                        MouseArea {
                            id: resultMouse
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

                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    text: KM.KrystalAppModel.ready
                        ? "No installed applications found"
                        : "Scanning installed applications…"
                    color: KM.Palette.foreground
                    opacity: 0.55
                    font.pixelSize: 12
                    visible: root.results.length === 0
                }
            }
        }
    }

    // Search is a fresh view every time it opens; do not carry the previous
    // query into the next visit.
    onActiveChanged: {
        if (root.active)
            Qt.callLater(root.takeFocus);
        else
            root.reset();
    }

    Component.onCompleted: {
        if (root.active) root.takeFocus();
    }
}
