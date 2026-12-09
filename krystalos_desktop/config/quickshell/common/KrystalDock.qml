// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Shared KrystalOS dock content. The window base owns the layer-shell surface and
// its placement, so this component is only the visible pill. Keeping the
// surface no larger than the pill also stops it from swallowing input meant
// for ordinary windows.
import QtQuick
import qs.common as KM

Item {
    id: root

    // One surface renders the shell controls, the other renders pinned and
    // running applications. Keeping them as separate docks gives the app strip
    // room to grow without moving Start, Search and Dashboard.
    property string section: "applications"

    readonly property alias dockItem: dockFrame
    readonly property bool controls: root.section === "controls"
    readonly property bool vertical: KM.KrystalDockSettings.edge === "left"
        || KM.KrystalDockSettings.edge === "right"
    // Real compositor windows, one entry per application with its windows
    // grouped together. Reading KrystalDockRunning.build() also registers the
    // WindowModel revision and installed-app model as binding dependencies.
    readonly property var runningEntries: root.controls
        ? [] : KM.KrystalDockRunning.build()
    // The controls dock owns exactly the three shell launchers. The application
    // dock owns pins and running apps that are not already pinned, so a pinned
    // app never appears twice.
    readonly property var entries: {
        if (root.controls)
            return KM.KrystalDockApps.dockEntries;

        const pins = KM.KrystalDockPins.entries;
        const running = root.runningEntries;

        const runningByDesktop = {};
        const runningByNative = {};
        for (const group of running) {
            if (group.desktopId)
                runningByDesktop[group.desktopId] = group;
            if (group.nativeId)
                runningByNative[group.nativeId] = group;
        }

        const pinnedDesktop = {};
        const pinnedNative = {};
        const decoratedPins = [];
        for (const pin of pins) {
            const group = pin.nativeId
                ? runningByNative[pin.nativeId]
                : (pin.desktopId ? runningByDesktop[pin.desktopId] : null);
            if (pin.desktopId)
                pinnedDesktop[pin.desktopId] = true;
            if (pin.nativeId)
                pinnedNative[pin.nativeId] = true;
            decoratedPins.push({
                id: pin.id,
                label: pin.label,
                icon: pin.icon,
                desktopId: pin.desktopId,
                desktopFile: pin.desktopFile,
                nativeId: pin.nativeId,
                menu: pin.menu,
                pinned: true,
                running: !!group,
                active: group ? group.active : false,
                winIds: group ? group.winIds : [],
                pids: group ? group.pids : [],
                winCount: group ? group.winCount : 0,
                // Up to five dots: one per open window, with a cap so a large
                // window count cannot overflow the dock cell.
                windowCount: group ? Math.min(group.winCount, 5) : 0
            });
        }

        const extras = running.filter(group => group.nativeId
            ? !pinnedNative[group.nativeId]
            : (!group.desktopId || !pinnedDesktop[group.desktopId]));
        for (const group of extras) {
            group.pinned = false;
            group.windowCount = Math.min(group.winCount, 5);
        }
        return decoratedPins.concat(extras);
    }
    readonly property real contentWidth: row.implicitWidth + dockFrame.padding * 2
    readonly property real contentHeight: row.implicitHeight + dockFrame.padding * 2

    visible: KM.KrystalDockSettings.enabled
    readonly property bool hovered: dockHover.hovered

    HoverHandler {
        id: dockHover
    }

    Rectangle {
        id: dockFrame
        readonly property real padding: KM.Metrics.spaceSm
        readonly property bool vertical: KM.KrystalDockSettings.edge === "left"
            || KM.KrystalDockSettings.edge === "right"

        anchors.fill: parent
        radius: width < height ? width / 2 : height / 2
        color: KM.Palette.glass ? KM.Palette.glassTint : KM.Palette.pillTint
        border {
            width: 1
            color: KM.Palette.pillBorder
        }

        Grid {
            id: row
            anchors.centerIn: parent
            columns: dockFrame.vertical ? 1 : Math.max(1, root.entries.length)
            rows: dockFrame.vertical ? Math.max(1, root.entries.length) : 1
            spacing: KM.KrystalDockSettings.spacing

            Repeater {
                model: root.entries

                Item {
                    id: cell
                    property bool searchBar: modelData.searchBar === true
                    width: cell.searchBar
                        ? (root.vertical ? KM.KrystalDockSettings.height
                            : KM.KrystalDockSettings.searchBarWidth)
                        : Math.max(KM.KrystalDockSettings.backplateSize,
                                   KM.KrystalDockSettings.iconSize)
                            + KM.Metrics.spaceSm
                    // The cell itself is only as tall as the icon. The row of
                    // window dots sits in the pill's bottom padding below it, so
                    // adding dots never changes the icon-to-icon spacing.
                    height: cell.searchBar && root.vertical
                        ? KM.KrystalDockSettings.searchBarHeight
                        : Math.max(KM.KrystalDockSettings.backplateSize,
                                   KM.KrystalDockSettings.iconSize)

                    property bool menuActive: !!modelData.menu
                        && KM.KrystalDockState.menu === modelData.menu
                    property bool running: modelData.running === true
                    property bool pinned: modelData.pinned === true
                    property int windowCount: modelData.windowCount || 0
                    property bool active: menuActive
                        || (running && modelData.active === true)
                    property bool bundledIcon: !!modelData.menu || !!modelData.nativeId
                    property bool hovered: buttonMouse.containsMouse

                    Rectangle {
                        id: buttonSurface
                        anchors.centerIn: parent
                        visible: !cell.searchBar
                        width: KM.KrystalDockSettings.backplateSize
                        height: width
                        radius: KM.KrystalDockSettings.iconRadius
                        // The focused app is marked with an outline rather than
                        // a filled accent backplate. Hover keeps the subtle
                        // shared control tint.
                        color: cell.active ? "transparent"
                            : KM.Palette.controlHover
                        opacity: cell.active ? 1 : (cell.hovered ? 0.9 : 0.6)
                        border {
                            width: cell.active ? 2 : 0
                            color: KM.Palette.accent
                        }
                        scale: cell.hovered ? KM.KrystalDockSettings.hoverScale : 1

                        Behavior on scale {
                            NumberAnimation {
                                duration: KM.Metrics.animationMs
                                easing.type: Easing.OutBack
                            }
                        }

                        KM.KrystalIcon {
                            anchors.centerIn: parent
                            visible: cell.bundledIcon
                            name: modelData.nativeId || modelData.icon
                            size: KM.KrystalDockSettings.iconSize
                            iconColor: cell.active ? KM.Palette.accent
                                : cell.hovered ? KM.Palette.surface
                                : KM.Palette.foreground
                        }

                        KM.AppIcon {
                            anchors.centerIn: parent
                            visible: !cell.bundledIcon
                            icon: modelData.icon
                            desktopId: modelData.desktopId || modelData.id
                            size: KM.KrystalDockSettings.iconSize
                        }
                    }

                    Row {
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            top: parent.bottom
                            topMargin: 3
                        }
                        spacing: 3
                        visible: cell.windowCount > 0

                        Repeater {
                            model: cell.windowCount

                            Rectangle {
                                width: 4
                                height: 4
                                radius: 2
                                color: cell.active ? KM.Palette.accent
                                    : KM.Palette.foreground
                                opacity: cell.active ? 1 : 0.7
                            }
                        }
                    }

                    // The Search control is an inset bar with a placeholder
                    // instead of a square icon. The dock is not focusable, so
                    // clicking it opens the focusable Search overlay.
                    Rectangle {
                        anchors.centerIn: parent
                        visible: cell.searchBar
                        width: cell.width - KM.Metrics.spaceSm
                        height: KM.KrystalDockSettings.searchBarHeight
                        radius: height / 2
                        color: cell.hovered || cell.menuActive
                            ? KM.Palette.controlHover : KM.Palette.pillTint
                        border {
                            width: 1
                            color: cell.menuActive
                                ? KM.Palette.accent : KM.Palette.pillBorder
                        }

                        Row {
                            anchors.verticalCenter: parent.verticalCenter
                            x: root.vertical
                                ? (parent.width - width) / 2
                                : KM.Metrics.spaceMd
                            spacing: KM.Metrics.spaceSm

                            KM.DockIcon {
                                kind: "search"
                                size: 16
                                iconColor: KM.Palette.foreground
                            }

                            Text {
                                visible: !root.vertical
                                text: modelData.label
                                color: KM.Palette.foreground
                                opacity: 0.65
                                font.pixelSize: 12
                            }
                        }
                    }

                    // Unpinned applications get a short marker above the icon;
                    // pinned apps already have a permanent home in the dock.
                    Rectangle {
                        anchors {
                            horizontalCenter: parent.horizontalCenter
                            bottom: parent.top
                            bottomMargin: 1
                        }
                        width: 16
                        height: 2
                        radius: 1
                        color: cell.active ? KM.Palette.accent
                            : KM.Palette.foreground
                        opacity: 0.8
                        visible: cell.running && !cell.pinned
                    }

                    MouseArea {
                        id: buttonMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor

                        onEntered: {
                            if (!KM.KrystalDockSettings.showTooltips
                                    || cell.searchBar)
                                return;
                            tooltip.anchorItem = cell;
                            tooltip.text = modelData.label;
                            tooltip.open = true;
                        }
                        onExited: {
                            if (tooltip.anchorItem === cell)
                                tooltip.open = false;
                        }

                        onClicked: event => {
                            if (event.button === Qt.RightButton) {
                                tooltip.open = false;
                                if (modelData.pinned || modelData.running) {
                                    const point = buttonMouse.mapToItem(
                                        dockFrame, event.x, event.y);
                                    contextMenu.show(dockFrame, point, modelData);
                                }
                                return;
                            }
                            // A left click anywhere in either dock dismisses an
                            // open application context menu.
                            tooltip.open = false;
                            KM.KrystalDockState.closeDockContext();
                            if (modelData.menu) {
                                KM.KrystalDockState.toggle(modelData.menu);
                            } else if (modelData.running
                                    && modelData.winIds
                                    && modelData.winIds.length) {
                                KM.KrystalDockRunning.toggle(modelData);
                            } else if (modelData.nativeId) {
                                KM.KrystalNativeApps.launch(modelData.nativeId);
                            } else {
                                KM.KrystalAppModel.launch(modelData);
                            }
                        }
                    }
                }
            }
        }
    }

    KM.KrystalDockContextMenu {
        id: contextMenu
        anchorItem: dockFrame
    }

    KM.KrystalDockTooltipWindow {
        id: tooltip
    }

    Connections {
        target: KM.KrystalDockState
        function onMenuChanged() { contextMenu.close(); }
    }

    Component.onCompleted: {
        console.log("[KrystalOS] dock created — edge=" + KM.KrystalDockSettings.edge);
    }
}
