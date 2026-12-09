// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Panel design tokens. Krystal Settings edits these live and KrystalSettingsStore
// persists them, so the views never need to know where a value came from.
pragma Singleton

import QtQuick
import Quickshell

Singleton {
    readonly property bool light: KrystalTheme.light

    // Geometry
    property int panelHeight: 34
    property int pillHeight: 26
    property int sideMargin: 10
    property int pillRadius: 12
    property int controlRadius: 8
    property int fontSize: 12
    property int iconSize: 15
    property int calendarWidth: 680
    property int calendarHeight: 520
    property real pillOpacity: 0.30

    // Placement and content
    property string edge: "top"
    property int workspaceCount: 10
    property bool showLauncher: true
    property bool showWorkspaces: true
    property bool showCalendar: true
    property bool showTray: true
    property bool showStatus: true
    property bool showCalendarNotifications: true
    property bool showCalendarMedia: true
    property string panelClockFormat: "ddd d MMM  HH:mm"
    property string calendarClockFormat: "HH:mm"
    property string calendarDateFormat: "dddd, d MMMM yyyy"

    // Palette. The panel bar stays transparent so the compositor blur shows the
    // desktop; pills are only a faint tint above that blur.
    readonly property color panelFill:
        KrystalTheme.glass && KrystalTheme.transparencyIntensity > 0.01
            ? "transparent" : (light ? "#f5f6f8" : "#11141b")
    readonly property color surface: KrystalTheme.surface
    readonly property color pill: KrystalTheme.glass
        ? KrystalTheme.glassColor(KrystalTheme.surface,
            light ? 0.85 : pillOpacity)
        : (light ? "#eceff3" : "#181f29")
    readonly property color pillBorder: KrystalTheme.pillBorder
    readonly property color text: KrystalTheme.foreground
    readonly property color subtext: light ? "#4b5563" : "#8b96ab"
    readonly property color dim: light ? "#6b7280" : "#5f6a80"
    readonly property color accent: KrystalTheme.accentActive
    readonly property color accentSoft: Qt.lighter(accent, 1.25)
    readonly property color accentInk: light ? "#ffffff" : "#0b111b"
    readonly property color hover: KrystalTheme.controlHover
    readonly property color active: light ? "#d9eaf7" : "#1b2a3a"

    // Motion language shared by every panel surface.
    readonly property int motionFast: 90
    readonly property int motionBase: 150
    readonly property int motionSlow: 220
    readonly property real motionEnterScale: 0.965
    readonly property int motionEnterOffset: 10
}
