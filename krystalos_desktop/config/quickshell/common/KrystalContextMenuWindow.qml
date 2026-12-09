// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Shared popup surface for right-click menus. Menus are their own Wayland
// popup windows instead of rectangles inside an app surface, so Normal Mode can
// give them the same backdrop blur as a titlebar. Light Mode stays flat.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common as KM

PopupWindow {
    id: root

    property var anchorItem: null
    property bool open: false
    property var actions: []
    property int selectedIndex: 0
    property real menuX: 0
    property real menuY: 0
    property real maxX: 680
    property real maxY: 600

    readonly property real menuWidth: 220
    readonly property real menuHeight: root.actions.length * 32 + 6

    width: root.menuWidth
    height: root.menuHeight
    visible: root.open
    color: "transparent"
    surfaceFormat.opaque: false
    grabFocus: true

    anchor.item: root.anchorItem
    anchor.rect.x: root.menuX
    anchor.rect.y: root.menuY

    // A popup grab can close the window on an outside click before the parent
    // catcher sees it. Keep the shared open state in sync either way.
    onClosed: root.open = false

    // The popup window only exists once it is shown, so focusing the row area
    // from place() can happen too early. Re-apply focus after it is visible.
    onVisibleChanged: {
        if (root.visible) {
            Qt.callLater(() => {
                if (root.visible && surface)
                    surface.forceActiveFocus();
            });
        }
    }

    // Exactly the same compositor backdrop blur as the glass titlebar. The
    // region follows the menu's rounded surface so its corners stay crisp.
    BackgroundEffect.blurRegion: KM.Palette.glass ? menuBlur : null

    Region {
        id: menuBlur
        item: surface
        radius: surface.radius
    }

    function close() {
        root.open = false;
    }

    function place(px, py, count) {
        const height = count * 32 + 6;
        root.menuX = Math.max(0, Math.min(px, root.maxX - root.menuWidth));
        root.menuY = Math.max(0, Math.min(py, root.maxY - height));
        root.selectedIndex = 0;
        root.open = true;
        root.anchor.updateAnchor();
    }

    Rectangle {
        id: surface
        anchors.fill: parent
        radius: KM.Metrics.radius
        color: KM.Palette.glass
            ? KM.Palette.titleBarTint : KM.Palette.surface
        border {
            width: 1
            color: KM.Palette.glass
                ? KM.Palette.titleBarBorder : KM.Palette.pillBorder
        }
        focus: root.open
        Keys.enabled: true

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Escape) {
                root.close();
                event.accepted = true;
            } else if (event.key === Qt.Key_Down || event.key === Qt.Key_Up) {
                if (!root.actions.length) return;
                const delta = event.key === Qt.Key_Down ? 1 : -1;
                root.selectedIndex = (root.selectedIndex + delta + root.actions.length)
                    % root.actions.length;
                event.accepted = true;
            } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                const action = root.actions[root.selectedIndex];
                if (action && action.enabled !== false) {
                    action.run();
                    root.close();
                }
                event.accepted = true;
            }
        }

        Column {
            id: actionColumn
            anchors {
                fill: parent
                margins: KM.Metrics.spaceXs
            }
            spacing: 2

            Repeater {
                model: root.actions

                KM.FilesContextAction {
                    label: modelData.label
                    hint: modelData.hint
                    enabled: modelData.enabled !== false
                    accent: !!modelData.accent
                    selected: index === root.selectedIndex
                    onHovered: root.selectedIndex = index
                    onTriggered: {
                        modelData.run();
                        root.close();
                    }
                }
            }
        }
    }
}
