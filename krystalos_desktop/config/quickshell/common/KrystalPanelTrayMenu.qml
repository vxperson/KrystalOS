// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// QML-drawn system-tray menu. It lives in a full-screen layer surface (like the
// panel action popup) because popup windows cannot reliably anchor to a
// layer-shell bar; the visible card is right-aligned under the panel.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common as KM

PanelWindow {
    id: root

    property var trayItem: null
    property var currentMenu: null
    property var menuStack: []
    property bool synthetic: false
    property bool closing: false
    property real reveal: 0

    readonly property bool requestedOpen: KM.KrystalDockState.panelPopup === "tray"

    visible: root.requestedOpen || root.closing
    screen: KM.KrystalPanelHost.barWindow
        ? KM.KrystalPanelHost.barWindow.screen
        : (Quickshell.screens.length > 0 ? Quickshell.screens[0] : null)
    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    surfaceFormat.opaque: false
    color: "transparent"

    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    Behavior on reveal {
        NumberAnimation {
            duration: root.closing
                ? KM.KrystalPanelTheme.motionFast
                : KM.KrystalPanelTheme.motionBase
            easing.type: Easing.OutCubic
        }
    }

    Timer {
        id: hideTimer
        interval: KM.KrystalPanelTheme.motionFast + 20
        repeat: false
        onTriggered: {
            root.closing = false;
            root.currentMenu = null;
            root.menuStack = [];
            root.synthetic = false;
            root.trayItem = null;
        }
    }

    onRequestedOpenChanged: {
        if (root.requestedOpen) {
            hideTimer.stop();
            root.closing = false;
            root.reveal = 0;
            Qt.callLater(() => {
                if (root.requestedOpen)
                    root.reveal = 1;
            });
        } else if (root.reveal > 0 || root.visible) {
            root.closing = true;
            root.reveal = 0;
            hideTimer.restart();
        }
    }

    BackgroundEffect.blurRegion: KM.Palette.glass ? menuBlur : null

    Region {
        id: menuBlur
        item: menuCard
        radius: menuCard.radius
    }

    MouseArea {
        anchors.fill: parent
        onPressed: KM.KrystalDockState.closePanelPopup()
    }

    Rectangle {
        id: menuCard
        x: parent.width - width - KM.KrystalPanelTheme.sideMargin
        y: KM.KrystalPanelTheme.edge === "bottom"
            ? parent.height - height - KM.KrystalPanelTheme.panelHeight - 6
            : KM.KrystalPanelTheme.panelHeight + 6
        width: 248
        height: Math.min(400, Math.max(48, content.implicitHeight + 16))
        radius: KM.KrystalPanelTheme.pillRadius
        color: KM.Palette.glass
            ? (KM.KrystalTheme.light ? "#e6f5f6f8" : "#c711141b")
            : KM.Palette.surface
        border {
            width: 1
            color: KM.KrystalPanelTheme.pillBorder
        }
        opacity: root.reveal
        scale: KM.KrystalPanelTheme.motionEnterScale
            + (1 - KM.KrystalPanelTheme.motionEnterScale) * root.reveal
        transform: Translate {
            y: (KM.KrystalPanelTheme.edge === "bottom" ? 1 : -1)
                * (1 - root.reveal) * KM.KrystalPanelTheme.motionEnterOffset
        }

        Flickable {
            id: flick
            anchors {
                fill: parent
                margins: 4
            }
            contentHeight: content.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: content
                width: flick.width
                spacing: 2

                Rectangle {
                    width: parent.width
                    height: 30
                    radius: 7
                    visible: root.menuStack.length > 0
                    color: backMouse.containsMouse
                        ? KM.KrystalPanelTheme.hover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "‹ Back"
                        color: KM.KrystalPanelTheme.text
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: backMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: root.goBack()
                    }
                }

                Repeater {
                    model: root.synthetic ? 1 : opener.children

                    Item {
                        id: row
                        property var entry: modelData
                        width: content.width
                        height: root.synthetic
                            ? 34 : ((entry && entry.isSeparator) ? 9 : 30)

                        Rectangle {
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                            }
                            height: 1
                            visible: !root.synthetic && entry
                                && entry.isSeparator
                            color: KM.KrystalPanelTheme.pillBorder
                        }

                        Rectangle {
                            anchors.fill: parent
                            visible: !root.synthetic && entry
                                && !entry.isSeparator
                            radius: 7
                            color: rowMouse.containsMouse && entry
                                && entry.enabled !== false
                                ? KM.KrystalPanelTheme.hover : "transparent"
                        }

                        Text {
                            anchors {
                                left: parent.left
                                leftMargin: KM.Metrics.spaceSm
                                right: parent.right
                                rightMargin: KM.Metrics.spaceSm
                                verticalCenter: parent.verticalCenter
                            }
                            text: root.synthetic
                                ? ("Activate " + (root.trayItem ? root.trayItem.title : "app"))
                                : (entry ? entry.text : "")
                            color: KM.KrystalPanelTheme.text
                            opacity: root.synthetic || !entry
                                || entry.enabled !== false ? 1 : 0.4
                            elide: Text.ElideRight
                            font.pixelSize: 11
                        }

                        Text {
                            anchors {
                                right: parent.right
                                rightMargin: KM.Metrics.spaceSm
                                verticalCenter: parent.verticalCenter
                            }
                            visible: !root.synthetic && entry
                                && entry.hasChildren
                            text: "›"
                            color: KM.KrystalPanelTheme.text
                            font.pixelSize: 15
                        }

                        Text {
                            anchors {
                                left: parent.left
                                leftMargin: KM.Metrics.spaceSm
                                verticalCenter: parent.verticalCenter
                            }
                            visible: !root.synthetic && entry
                                && entry.checkState !== Qt.Unchecked
                            text: entry && entry.checkState === Qt.Checked
                                ? "✓" : "•"
                            color: KM.KrystalPanelTheme.accent
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: rowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (root.synthetic) {
                                    if (root.trayItem && root.trayItem.activate)
                                        root.trayItem.activate();
                                    root.close();
                                } else {
                                    root.trigger(entry);
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    QsMenuOpener {
        id: opener
    }

    function close() {
        KM.KrystalDockState.closePanelPopup();
    }

    function show(item) {
        if (!item)
            return;
        root.trayItem = item;
        root.menuStack = [];
        if (item.menu) {
            root.synthetic = false;
            root.currentMenu = item.menu;
            opener.menu = root.currentMenu;
        } else {
            root.synthetic = true;
            root.currentMenu = null;
        }
        KM.KrystalDockState.openPanelPopup("tray");
    }

    function openSubmenu(entry) {
        if (!entry || !entry.hasChildren)
            return;
        const next = root.menuStack.slice();
        next.push(root.currentMenu);
        root.menuStack = next;
        root.currentMenu = entry;
        opener.menu = entry;
    }

    function goBack() {
        if (root.menuStack.length === 0)
            return;
        const previous = root.menuStack[root.menuStack.length - 1];
        const next = root.menuStack.slice(0, root.menuStack.length - 1);
        root.menuStack = next;
        root.currentMenu = previous;
        opener.menu = previous;
    }

    function trigger(entry) {
        if (!entry || entry.enabled === false)
            return;
        if (entry.hasChildren) {
            root.openSubmenu(entry);
            return;
        }
        if (typeof entry.triggered === "function")
            entry.triggered();
        else if (typeof entry.sendTriggered === "function")
            entry.sendTriggered();
        root.close();
    }
}
