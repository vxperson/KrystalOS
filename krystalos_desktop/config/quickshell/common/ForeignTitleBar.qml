// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Titlebar overlay for a non-KrystalOS window. It tracks the compositor's
// window geometry and sits just above the window. The window's own decoration
// is disabled by the compositor adapter, so there is exactly one titlebar.
import Quickshell
import QtQuick
import qs.common as KM

PanelWindow {
    id: root

    property string windowId: ""
    property string windowTitle: ""
    property string windowAppId: ""
    property int windowX: 0
    property int windowY: 0
    property int windowWidth: 0
    property int windowHeight: 0
    property bool windowMaximized: false
    property bool windowMinimized: false
    property bool windowFullscreen: false
    property bool windowActive: false
    property string windowKind: "kwin"

    readonly property int barHeight: 36
    // The bottom of the bar overlaps the window so its rounded top corners
    // are hidden and the two surfaces look like a single attached window.
    readonly property int overlap: 6

    // Dragging uses the pointer position reported by the compositor and moves
    // the window by setting its geometry directly. Deriving the pointer from
    // this overlay (mapToGlobal) feeds back on the bar's own movement, and
    // KWin's slotWindowMove() grabs the pointer and vibrates. Neither is used.
    property bool dragging: false
    property int dragStartCursorX: 0
    property int dragStartCursorY: 0
    property int dragStartWindowX: 0
    property int dragStartWindowY: 0

    readonly property int effectiveX: windowX
    readonly property int effectiveY: windowY

    readonly property var targetScreen: {
        const screens = Quickshell.screens;
        if (!screens || screens.length === 0) return null;

        const px = effectiveX + windowWidth / 2;
        const py = effectiveY + Math.min(barHeight, windowHeight) / 2;
        for (let i = 0; i < screens.length; i++) {
            const s = screens[i];
            if (px >= s.x && px < s.x + s.width
                    && py >= s.y && py < s.y + s.height) {
                return s;
            }
        }
        return screens[0];
    }

    // A Wayland client can briefly see a 0x0 placeholder screen when the
    // compositor is reacquiring its DRM output after a VT switch. Falling back
    // to the window's own geometry keeps the bar visible instead of collapsing
    // it to zero width while the real screen comes back.
    readonly property int screenX: targetScreen ? targetScreen.x : 0
    readonly property int screenY: targetScreen ? targetScreen.y : 0
    readonly property int screenWidth: targetScreen && targetScreen.width > 0
        ? targetScreen.width : effectiveX + windowWidth

    screen: targetScreen
    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore
    surfaceFormat.opaque: false
    color: "transparent"

    anchors {
        top: true
        left: true
    }
    margins {
        top: Math.max(0, effectiveY - barHeight + overlap - screenY)
        left: effectiveX - screenX
    }

    implicitWidth: Math.max(0, Math.min(
        windowWidth,
        screenWidth - margins.left
    ))
    implicitHeight: barHeight

    visible: windowWidth > 0 && windowHeight > 0
        && !windowMinimized && !windowFullscreen

    // Exposed so the Normal Mode subclass can blur the bar itself.
    readonly property alias barItem: bar.barItem

    Component.onCompleted: {
        console.log(`[KrystalOS] titlebar created for ${windowAppId || "window"}`);
    }

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        cursorShape: root.dragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        onPressed: mouse => {
            root.dragStartCursorX = KM.WindowModel.cursorX;
            root.dragStartCursorY = KM.WindowModel.cursorY;
            root.dragStartWindowX = root.windowX;
            root.dragStartWindowY = root.windowY;
            root.dragging = false;
            KM.WindowModel.activate(root.windowId);
        }

        onPositionChanged: mouse => {
            if (!pressed) return;
            const dx = KM.WindowModel.cursorX - root.dragStartCursorX;
            const dy = KM.WindowModel.cursorY - root.dragStartCursorY;
            if (!root.dragging
                    && (Math.abs(dx) > 4 || Math.abs(dy) > 4)) {
                root.dragging = true;
            }
            if (root.dragging) {
                KM.WindowModel.moveWindowTo(
                    root.windowId,
                    root.dragStartWindowX + dx,
                    root.dragStartWindowY + dy
                );
            }
        }

        onReleased: {
            root.dragging = false;
        }

        onDoubleClicked: {
            if (!root.dragging) KM.WindowModel.toggleMaximize(root.windowId)
        }
        onClicked: {
            if (!root.dragging) KM.WindowModel.activate(root.windowId)
        }
    }

    TitleBar {
        id: bar
        anchors.fill: parent
        title: root.windowTitle || root.windowAppId || "Window"
        maximized: root.windowMaximized
        controlsPill: true
        showBackground: true
        opacity: root.windowActive ? 1 : 0.82

        onCloseRequested: KM.WindowModel.closeWindow(root.windowId)
        onMinimizeRequested: KM.WindowModel.minimizeWindow(root.windowId)
        onMaximizeRequested: KM.WindowModel.toggleMaximize(root.windowId)
    }
}
