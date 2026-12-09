// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// One edge-aware launcher surface for both Start and Search. Keeping a single
// window is what makes the switch feel like one panel: the surface morphs
// between the two sizes while the views slide past each other. The panel
// enters from the dock's edge (bottom, top, left or right).
//
// The layer-shell surface is deliberately kept at the largest panel size. Only
// the panel item inside it changes size during the switch, so the compositor
// never has to reallocate the surface buffer 60 times a second.
import QtQuick
import Quickshell
import qs.common as KM

PanelWindow {
    id: root

    property var modelData
    screen: modelData

    readonly property int startWidth: 680
    readonly property int startHeight: 600
    readonly property int searchWidth: 620
    readonly property int searchHeight: 520

    readonly property string dockEdge: KM.KrystalDockSettings.edge
    readonly property bool verticalEdge:
        dockEdge === "left" || dockEdge === "right"
    readonly property real dockOffset: KM.KrystalDockSettings.edgeMargin
        + KM.KrystalDockSettings.height + KM.Metrics.spaceSm
        + (KM.KrystalPanelTheme.edge === root.dockEdge
            ? KM.KrystalPanelTheme.panelHeight : 0)

    // Fixed surface geometry: large enough for Start, transparent anywhere the
    // smaller Search panel does not paint.
    readonly property int surfaceWidth: screen && screen.width > 0
        ? Math.min(root.startWidth, root.verticalEdge
            ? screen.width - root.dockOffset - KM.Metrics.spaceLg
            : screen.width - KM.Metrics.spaceLg * 2)
        : root.startWidth
    readonly property int surfaceHeight: screen && screen.height > 0
        ? Math.min(root.startHeight, root.verticalEdge
            ? screen.height - KM.Metrics.spaceLg * 2
            : screen.height - root.dockOffset - KM.Metrics.spaceLg)
        : root.startHeight

    // The menu currently painted by this surface. It intentionally survives a
    // close so the panel keeps its last size while it slides down.
    property string shownMenu: "start"
    property bool launcherOpen: false
    property bool horizontalAnimation: false
    // 0 = Start, 1 = Search. Animating one value keeps the two pages' edges
    // touching exactly and lets the panel size follow the same curve.
    property real switchProgress: 0

    readonly property int panelWidth: Math.min(
        Math.round(startWidth + (searchWidth - startWidth) * switchProgress),
        root.surfaceWidth)
    readonly property int panelHeight: Math.min(
        Math.round(startHeight + (searchHeight - startHeight) * switchProgress),
        root.surfaceHeight)

    readonly property real startX: -startWidth * switchProgress
    readonly property real searchX: startWidth * (1 - switchProgress)

    readonly property alias panelItem: panel
    readonly property int slideDuration: KM.Metrics.animationMs * 2

    property bool surfaceVisible: false
    // The panel is positioned inside the fixed surface. Shown and hidden
    // coordinates are chosen from the dock edge so Start/Search always slide
    // in from the side the dock is attached to.
    readonly property real shownX: root.dockEdge === "right"
        ? root.surfaceWidth - root.panelWidth
        : (root.dockEdge === "left"
            ? 0 : (root.surfaceWidth - root.panelWidth) / 2)
    readonly property real shownY: root.dockEdge === "bottom"
        ? root.surfaceHeight - root.panelHeight
        : (root.dockEdge === "top"
            ? 0 : (root.surfaceHeight - root.panelHeight) / 2)
    readonly property real hiddenX: root.dockEdge === "left"
        ? -(root.panelWidth + KM.Metrics.spaceLg)
        : (root.dockEdge === "right"
            ? root.surfaceWidth + KM.Metrics.spaceLg : root.shownX)
    readonly property real hiddenY: root.dockEdge === "bottom"
        ? root.surfaceHeight + KM.Metrics.spaceLg
        : (root.dockEdge === "top"
            ? -(root.panelHeight + KM.Metrics.spaceLg) : root.shownY)
    property real panelX: hiddenX
    property real panelY: hiddenY

    visible: root.surfaceVisible
    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore
    focusable: true
    surfaceFormat.opaque: false
    color: "transparent"

    implicitWidth: root.surfaceWidth
    implicitHeight: root.surfaceHeight

    readonly property real centerX: screen && screen.width > root.surfaceWidth
        ? (screen.width - root.surfaceWidth) / 2 : 0
    readonly property real centerY: screen && screen.height > root.surfaceHeight
        ? (screen.height - root.surfaceHeight) / 2 : 0

    anchors.left: !root.verticalEdge || root.dockEdge === "left"
    anchors.right: root.dockEdge === "right"
    anchors.top: root.verticalEdge || root.dockEdge === "top"
    anchors.bottom: root.dockEdge === "bottom"
    margins.left: root.dockEdge === "left"
        ? root.dockOffset : (root.verticalEdge ? 0 : root.centerX)
    margins.right: root.dockEdge === "right" ? root.dockOffset : 0
    margins.top: root.dockEdge === "top"
        ? root.dockOffset : (root.verticalEdge ? root.centerY : 0)
    margins.bottom: root.dockEdge === "bottom" ? root.dockOffset : 0

    Behavior on switchProgress {
        enabled: root.horizontalAnimation
        NumberAnimation {
            duration: root.slideDuration
            easing.type: Easing.OutCubic
        }
    }
    Behavior on panelX {
        NumberAnimation {
            duration: root.slideDuration
            easing.type: Easing.OutCubic
        }
    }
    Behavior on panelY {
        NumberAnimation {
            duration: root.slideDuration
            easing.type: Easing.OutCubic
        }
    }

    function isFlyout(name) {
        return name === "start" || name === "search";
    }

    function applyMenu() {
        const menu = KM.KrystalDockState.menu;
        if (isFlyout(menu)) {
            hideTimer.stop();
            // Opening from nothing must not inherit a horizontal slide. A
            // switch, or reopening while the panel is still sliding down,
            // keeps the animated path.
            root.horizontalAnimation = root.surfaceVisible;
            root.shownMenu = menu;
            root.switchProgress = menu === "search" ? 1 : 0;
            root.surfaceVisible = true;
            root.launcherOpen = true;
            root.panelX = root.shownX;
            root.panelY = root.shownY;
            if (menu === "search") {
                Qt.callLater(() => searchView.takeFocus());
            } else if (menu === "start") {
                Qt.callLater(() => startPage.forceActiveFocus());
            }
        } else {
            if (!root.launcherOpen) {
                return;
            }
            root.launcherOpen = false;
            root.panelX = root.hiddenX;
            root.panelY = root.hiddenY;
            hideTimer.start();
        }
    }

    Component.onCompleted: {
        // Keep pointer input inside the painted panel even though the surface
        // is larger than Search. Transparent margins fall through to the
        // outside-click catcher underneath.
        root.mask = inputMask;

        const menu = KM.KrystalDockState.menu;
        if (isFlyout(menu)) {
            root.horizontalAnimation = false;
            root.shownMenu = menu;
            root.switchProgress = menu === "search" ? 1 : 0;
            root.surfaceVisible = true;
            root.launcherOpen = true;
            root.panelX = root.shownX;
            root.panelY = root.shownY;
            if (menu === "search") {
                Qt.callLater(() => searchView.takeFocus());
            } else if (menu === "start") {
                Qt.callLater(() => startPage.forceActiveFocus());
            }
        }
    }

    Connections {
        target: KM.KrystalDockState
        function onMenuChanged() { root.applyMenu(); }
    }

    Timer {
        id: hideTimer
        interval: root.slideDuration + 50
        onTriggered: {
            if (!root.launcherOpen) {
                root.surfaceVisible = false;
                root.panelX = root.hiddenX;
                root.panelY = root.hiddenY;
            }
        }
    }

    // Esc closes the launcher without stealing focus from the search field.
    Shortcut {
        sequence: "Escape"
        context: Qt.WindowShortcut
        onActivated: KM.KrystalDockState.close()
    }

    Rectangle {
        id: panel
        width: root.panelWidth
        height: root.panelHeight
        // Center the smaller Search panel inside the fixed Start surface and
        // keep both panels flush with the dock-facing edge.
        x: root.panelX
        y: root.panelY
        radius: 18
        color: KM.Palette.glass ? KM.Palette.glassTint : KM.Palette.surface
        border {
            width: 1
            color: KM.Palette.pillBorder
        }
        clip: true

        // Start and Search live side by side in the same clipped surface. At
        // any point their outer edges meet exactly, so the switch reads as one
        // panel sliding its content instead of two panels crossing over.
        Item {
            id: stage
            anchors.fill: parent
            clip: true

            Item {
                id: startPage
                width: root.startWidth
                height: root.startHeight
                x: root.startX
                enabled: root.launcherOpen && root.shownMenu === "start"
                focus: root.launcherOpen && root.shownMenu === "start"

                // Start has no text field of its own. Typing moves to Search
                // immediately and carries the first character across the slide.
                Keys.enabled: true
                Keys.onPressed: event => {
                    if (!root.launcherOpen || root.shownMenu !== "start") return;
                    if (event.text.length === 0) return;
                    if (event.modifiers
                        & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier)) return;
                    KM.KrystalDockState.beginSearch(event.text);
                    event.accepted = true;
                }

                KM.KrystalStartMenu {
                    anchors.fill: parent
                }
            }

            Item {
                id: searchPage
                width: root.searchWidth
                height: root.searchHeight
                x: root.searchX
                enabled: root.launcherOpen && root.shownMenu === "search"

                KM.KrystalSearch {
                    id: searchView
                    anchors.fill: parent
                    active: root.launcherOpen && root.shownMenu === "search"
                }
            }
        }
    }

    Region {
        id: inputMask
        item: panel
        radius: panel.radius
    }
}
