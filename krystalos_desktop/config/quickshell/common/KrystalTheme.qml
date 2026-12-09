// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// User-facing dark/light appearance mode, the global transparency switch and
// the intensity of the glass. Compositor Glass is separate: transparency
// effects only exist when the compositor supports them *and* the user has
// transparency enabled and blur turned on.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    id: root

    property string mode: "dark"          // dark | light
    property bool transparency: true
    property real transparencyIntensity: 1.0
    property color accent: "#7cc7f5"

    readonly property bool light: root.mode === "light"
    // A single user accent, adjusted for contrast when the surface is light.
    readonly property color accentActive: root.light
        ? Qt.darker(root.accent, 1.55) : root.accent
    readonly property bool compositorGlass:
        Quickshell.env("KRYSTALOS_MODE") !== "light"
    readonly property bool glass:
        root.compositorGlass && root.transparency && KrystalAnimations.blur

    readonly property color white: Qt.rgba(1, 1, 1, 1)
    readonly property color black: Qt.rgba(0, 0, 0, 1)

    // Keep the surface colour constant and only scale its alpha. Mixing the
    // RGB toward white/black made dark glass turn light around the middle of
    // the slider (and the reverse in light mode).
    function glassColor(base, maxAlpha) {
        const t = Math.max(0, Math.min(1, root.transparencyIntensity));
        const alpha = 1 - t * (1 - maxAlpha);
        return Qt.rgba(base.r, base.g, base.b, alpha);
    }

    // Opaque theme palette. Glass variants below layer translucency on top.
    readonly property color background: root.light ? "#f5f6f8" : "#10151c"
    readonly property color foreground: root.light ? "#1f2328" : "#e6edf3"
    readonly property color surface: root.light ? "#ffffff" : "#1b222c"
    readonly property color border: root.glass
        ? (root.light ? "#33000000" : "#26ffffff")
        : (root.light ? "#d0d7de" : "#3a4554")

    readonly property color glassTint: root.glass
        ? root.glassColor(root.surface, root.light ? 0.50 : 0.0)
        : root.surface
    readonly property color titleBarTint: root.glass
        ? root.glassColor(root.surface, root.light ? 0.80 : 0.078)
        : root.surface
    readonly property color titleBarBorder: root.glass
        ? (root.light ? "#33000000" : "#2bffffff")
        : root.border
    readonly property color pillTint: root.glass
        ? root.glassColor(root.surface, root.light ? 0.80 : 0.121)
        : (root.light ? "#eceff3" : "#181f29")
    readonly property color pillBorder: root.glass
        ? (root.light ? "#33000000" : "#33ffffff")
        : root.border
    readonly property color controlHover: root.glass
        ? root.glassColor(root.light ? root.background : root.surface,
            root.light ? 0.10 : 0.16)
        : (root.light ? "#e7ebf0" : "#252d39")
    readonly property color controlPressed: root.glass
        ? root.glassColor(root.light ? root.background : root.surface,
            root.light ? 0.18 : 0.24)
        : (root.light ? "#d9dee5" : "#303947")
    readonly property color tooltipBackground: root.glass
        ? root.glassColor(root.surface, 0.90)
        : (root.light ? "#ffffff" : "#1b222c")
    readonly property color tooltipText: root.light ? "#1f2328" : "#e6edf3"
}
