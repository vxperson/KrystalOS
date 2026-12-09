// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Layout values for the KrystalOS dock. The Settings app can change these later
// without touching the dock, its overlays or either window base.
pragma Singleton

import Quickshell

Singleton {
    // Supported now: bottom. top/left/right are reserved for the Settings app.
    property string edge: "bottom"
    property bool enabled: true

    property real edgeMargin: 16
    property real height: 68
    property real panelHeight: 40
    property real backplateSize: 52
    property real iconSize: 38
    property real iconRadius: 15
    property real spacing: 12
    property real hoverScale: 1.16
    // The dock's search control is a bar rather than a square button.
    property real searchBarWidth: 190
    property real searchBarHeight: 40

    property bool showTooltips: true
    property real tooltipDelay: 260
    // Hide the dock off-screen until the pointer reaches the screen edge.
    property bool smartHide: false
}
