// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode base for KrystalOS apps that should behave like ordinary desktop
// windows. A FloatingWindow is an xdg-toplevel, so KWin owns decorations,
// dragging, resizing, stacking and animations. Layer-shell is still used for
// the wallpaper and Light Mode's overlay titlebars.
import Quickshell
import QtQuick
import qs.common as KM

FloatingWindow {
    id: root

    // Quickshell's QsWindow already emits a `closed` signal, so the app state
    // uses a separate name. Content components work with either base through
    // these small compatibility properties. Persistent app windows wait for
    // their Start shortcut instead of covering the desktop at boot.
    property bool startsClosed: false
    property bool isClosed: root.startsClosed
    property bool nativeDecorations: true
    property bool collapsed: root.minimized
    property real windowScale: 1
    property real windowOpacity: 1

    // Native KrystalOS apps opt into the shared Start-menu launch mechanism by
    // declaring their id here. KWin keeps owning the frame; launch opens the
    // toplevel the first time and raises it on later clicks.
    property string appId: ""

    visible: !root.startsClosed
    color: "transparent"
    surfaceFormat.opaque: false

    function requestClose() {
        root.isClosed = true;
        root.visible = false;
    }

    function beginMove() {
        root.startSystemMove();
    }

    function beginResize(edges) {
        root.startSystemResize(edges);
    }

    function toggleMaximize() {
        root.maximized = !root.maximized;
    }

    function toggleMinimize() {
        root.minimized = !root.minimized;
    }

    onClosed: {
        root.isClosed = true;
        // Quickshell keeps its internal wants-visible flag set when KWin
        // closes a toplevel, so a later `visible = true` would be ignored.
        // Clear it here; the Start shortcut can then show the window again.
        root.visible = false;
    }

    Connections {
        target: KM.KrystalNativeApps
        function onLaunchRequested(id) {
            if (id !== root.appId || !root.appId) return;
            // A window that was closed keeps isClosed=true. Clear it before
            // showing so content (terminal PTY, file listing, focus sinks)
            // starts again instead of restoring an inert surface.
            root.isClosed = false;
            root.visible = true;
            root.minimized = false;
            // These surfaces already exist. KWin must activate the actual
            // toplevel to raise it above the launcher and other windows;
            // requestActivate alone only asks for keyboard focus.
            if (!KM.WindowModel.activateNative(root.title) && root.requestActivate)
                root.requestActivate();
        }
        function onRaiseRequested(id) {
            if (id !== root.appId || !root.appId) return;
            root.isClosed = false;
            root.visible = true;
            root.minimized = false;
            if (!KM.WindowModel.activateNative(root.title) && root.requestActivate)
                root.requestActivate();
        }
    }
}
