// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Static shell entries only. Installed applications come from real .desktop
// files through KrystalAppModel; no fake app entries belong here.
pragma Singleton

import Quickshell

Singleton {
    readonly property var dockEntries: [
        { id: "start", label: "Start", icon: "startmenu", menu: "start" },
        // The search control is rendered as a real bar by KrystalDock.qml. It
        // still opens the focusable Search overlay, which owns text input.
        { id: "search", label: "Search apps", icon: "search",
          menu: "search", searchBar: true }
    ]
}
