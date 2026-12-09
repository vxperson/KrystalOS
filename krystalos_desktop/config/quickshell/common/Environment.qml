// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Mode-derived values for UI modules. Values come from the environment
// exported by krystalos-session / krystalos-dev, so modules never need to
// parse config files themselves.
pragma Singleton

import Quickshell

Singleton {
    readonly property string mode: {
        const value = Quickshell.env("KRYSTALOS_MODE");
        return value === "light" ? "light" : "normal";
    }

    readonly property bool glass: mode === "normal"
    // Normal mode uses KWin's native QML decoration, so Quickshell overlays
    // are disabled there. Light mode (sway) still draws its own titlebars.
    readonly property bool nativeTitlebars:
        Quickshell.env("KRYSTALOS_NATIVE_TITLEBARS") === "1"
    readonly property string compositor: glass ? "kwin" : "sway"
    readonly property string shellConfig: glass ? "krystalos-normal" : "krystalos-light"
}
