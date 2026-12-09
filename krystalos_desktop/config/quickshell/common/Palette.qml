// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Shared colours. KrystalTheme owns the dark/light mode and transparency
// switch; this singleton is the stable import surface every view already uses.
pragma Singleton

import Quickshell
import QtQuick

Singleton {
    id: root

    readonly property bool glass: KrystalTheme.glass
    readonly property bool light: KrystalTheme.light

    readonly property color accent: KrystalTheme.accentActive

    readonly property color background: KrystalTheme.background
    readonly property color foreground: KrystalTheme.foreground
    readonly property color surface: KrystalTheme.surface
    readonly property color glassTint: KrystalTheme.glassTint
    readonly property color border: KrystalTheme.border
    readonly property color titleBarTint: KrystalTheme.titleBarTint
    readonly property color titleBarBorder: KrystalTheme.titleBarBorder
    readonly property color pillTint: KrystalTheme.pillTint
    readonly property color pillBorder: KrystalTheme.pillBorder
    readonly property color controlHover: KrystalTheme.controlHover
    readonly property color controlPressed: KrystalTheme.controlPressed
    readonly property color dangerHover: "#d94a42"

    // Compatibility aliases for tooltip and context-menu styling.
    readonly property color tooltipBackground: KrystalTheme.tooltipBackground
    readonly property color tooltipText: KrystalTheme.tooltipText
}
