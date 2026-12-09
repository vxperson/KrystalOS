// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Shared launch state for the apps that are part of KrystalOS itself. These are
// real shell-owned windows, not invented XDG desktop entries: Start holds a
// small shortcut strip for them, and the window bases open or restore the
// matching surface when a launch is requested.
pragma Singleton

import Quickshell

Singleton {
    id: root

    readonly property var apps: [
        { id: "terminal", name: "Krystal Terminal", icon: "terminal" },
        { id: "files", name: "Krystal Files", icon: "files" },
        { id: "calculator", name: "Krystal Calculator", icon: "calculator" },
        { id: "viewer", name: "Krystal Viewer", icon: "viewer" },
        { id: "settings", name: "Krystal Settings", icon: "settings" }
    ]

    readonly property var ids: ["terminal", "files", "calculator", "viewer",
        "settings"]

    property string lastLaunch: ""
    property int launchCount: 0

    signal launchRequested(string appId)
    // Raise an already running app without opening another Viewer session.
    signal raiseRequested(string appId)

    function raise(appId) {
        const id = String(appId || "");
        if (root.ids.indexOf(id) < 0) return false;
        root.raiseRequested(id);
        return true;
    }

    function launch(appId) {
        const id = String(appId || "");
        if (root.ids.indexOf(id) < 0) return false;

        root.lastLaunch = id;
        root.launchCount++;
        root.launchRequested(id);
        return true;
    }
}
