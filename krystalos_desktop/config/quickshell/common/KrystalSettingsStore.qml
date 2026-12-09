// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// File-backed persistence for Krystal Settings. The live singletons stay the
// source of truth while the shell runs; this scope loads them at startup and
// writes them whenever the Settings app calls KrystalSettings.save().
import QtQml
import Quickshell
import Quickshell.Io
import qs.common as KM

Scope {
    id: root

    readonly property string configHome: KM.KrystalDockPins.configHome
    readonly property string dir: configHome ? configHome + "/krystalos" : ""
    readonly property string filePath: dir ? dir + "/settings.json" : ""
    property string lastSystemTheme: ""

    Component.onCompleted: {
        if (root.dir)
            Quickshell.execDetached({ command: ["mkdir", "-p", root.dir] });
        // Apply the default live mode even before a settings file exists.
        root.applySystemTheme();
    }

    FileView {
        id: settingsFile
        path: root.filePath
        atomicWrites: true
        onLoaded: root.apply(settingsFile.text())
        onLoadFailed: {}
        onSaveFailed: console.log("[KrystalOS] could not save settings")
    }

    Connections {
        target: KM.KrystalSettings
        function onSaveRequested() { root.write(); }
        function onResetRequested() {
            root.reset();
            root.write();
        }
    }

    function write() {
        if (!root.filePath)
            return;
        settingsFile.setText(root.serialize());
        root.applySystemTheme();
    }

    function applySystemTheme() {
        const theme = KM.KrystalTheme;
        const key = theme.mode + ":" + (theme.transparency ? "1" : "0")
            + ":" + String(theme.accent) + ":"
            + String(theme.transparencyIntensity) + ":"
            + (KM.KrystalAnimations.blur ? "1" : "0");
        if (key === root.lastSystemTheme)
            return;
        root.lastSystemTheme = key;
        Quickshell.execDetached({
            command: ["krystalos-theme", theme.mode,
                theme.transparency ? "1" : "0", String(theme.accent),
                String(theme.transparencyIntensity),
                KM.KrystalAnimations.blur ? "1" : "0"]
        });
    }

    function apply(text) {
        let data;
        try {
            data = JSON.parse(String(text || "{}"));
        } catch (e) {
            return;
        }
        if (!data || typeof data !== "object")
            return;
        root.applyDock(data.dock || {});
        root.applyPanel(data.panel || {});
        root.applyTheme(data.appearance || {});
        root.applyDefaults(data.defaultApps || {});
        root.applyWallpapers(data.wallpapers || {});
        root.applySystemTheme();
    }

    function applyTheme(theme) {
        if (theme.mode === "light" || theme.mode === "dark")
            KM.KrystalTheme.mode = theme.mode;
        if (theme.transparency !== undefined)
            KM.KrystalTheme.transparency = !!theme.transparency;
        if (theme.accent !== undefined
                && /^#[0-9a-fA-F]{6,8}$/.test(String(theme.accent)))
            KM.KrystalTheme.accent = String(theme.accent);
        if (theme.transparencyIntensity !== undefined)
            KM.KrystalTheme.transparencyIntensity =
                Math.max(0, Math.min(1, Number(theme.transparencyIntensity)));
        const a = KM.KrystalAnimations;
        if (theme.animations !== undefined) a.enabled = !!theme.animations;
        if (theme.animationDuration !== undefined)
            a.duration = Math.max(0, Number(theme.animationDuration));
        if (theme.blur !== undefined) a.blur = !!theme.blur;
        if (theme.windowRadius !== undefined)
            a.windowRadius = Math.max(0, Number(theme.windowRadius));
    }

    function take(source, key, target, fallback) {
        if (source && source[key] !== undefined && source[key] !== null)
            target[0][target[1]] = source[key];
        return fallback;
    }

    function applyDock(dock) {
        const d = KM.KrystalDockSettings;
        if (dock.enabled !== undefined) d.enabled = !!dock.enabled;
        if (dock.edge !== undefined) d.edge = String(dock.edge);
        if (dock.height !== undefined) d.height = Number(dock.height);
        if (dock.backplateSize !== undefined) d.backplateSize = Number(dock.backplateSize);
        if (dock.iconSize !== undefined) d.iconSize = Number(dock.iconSize);
        if (dock.iconRadius !== undefined) d.iconRadius = Number(dock.iconRadius);
        if (dock.spacing !== undefined) d.spacing = Number(dock.spacing);
        if (dock.hoverScale !== undefined) d.hoverScale = Number(dock.hoverScale);
        if (dock.showTooltips !== undefined) d.showTooltips = !!dock.showTooltips;
        if (dock.smartHide !== undefined) d.smartHide = !!dock.smartHide;
        if (dock.searchBarWidth !== undefined) d.searchBarWidth = Number(dock.searchBarWidth);
        if (dock.searchBarHeight !== undefined) d.searchBarHeight = Number(dock.searchBarHeight);
    }

    function applyPanel(panel) {
        const p = KM.KrystalPanelTheme;
        if (panel.panelHeight !== undefined) p.panelHeight = Number(panel.panelHeight);
        if (panel.pillHeight !== undefined) p.pillHeight = Number(panel.pillHeight);
        if (panel.sideMargin !== undefined) p.sideMargin = Number(panel.sideMargin);
        if (panel.pillRadius !== undefined) p.pillRadius = Number(panel.pillRadius);
        if (panel.controlRadius !== undefined) p.controlRadius = Number(panel.controlRadius);
        if (panel.fontSize !== undefined) p.fontSize = Number(panel.fontSize);
        if (panel.iconSize !== undefined) p.iconSize = Number(panel.iconSize);
        if (panel.calendarWidth !== undefined) p.calendarWidth = Number(panel.calendarWidth);
        if (panel.calendarHeight !== undefined) p.calendarHeight = Number(panel.calendarHeight);
        if (panel.pillOpacity !== undefined) p.pillOpacity = Number(panel.pillOpacity);
        if (panel.edge !== undefined) p.edge = String(panel.edge);
        if (panel.workspaceCount !== undefined) p.workspaceCount = Number(panel.workspaceCount);
        if (panel.showLauncher !== undefined) p.showLauncher = !!panel.showLauncher;
        if (panel.showWorkspaces !== undefined) p.showWorkspaces = !!panel.showWorkspaces;
        if (panel.showCalendar !== undefined) p.showCalendar = !!panel.showCalendar;
        if (panel.showTray !== undefined) p.showTray = !!panel.showTray;
        if (panel.showStatus !== undefined) p.showStatus = !!panel.showStatus;
        if (panel.showCalendarNotifications !== undefined)
            p.showCalendarNotifications = !!panel.showCalendarNotifications;
        if (panel.showCalendarMedia !== undefined)
            p.showCalendarMedia = !!panel.showCalendarMedia;
        if (panel.panelClockFormat !== undefined)
            p.panelClockFormat = String(panel.panelClockFormat);
        if (panel.calendarClockFormat !== undefined)
            p.calendarClockFormat = String(panel.calendarClockFormat);
        if (panel.calendarDateFormat !== undefined)
            p.calendarDateFormat = String(panel.calendarDateFormat);
        // Older settings stored the accent with the panel block.
        if (panel.accent !== undefined
                && /^#[0-9a-fA-F]{6,8}$/.test(String(panel.accent)))
            KM.KrystalTheme.accent = String(panel.accent);
    }

    function applyDefaults(defaults) {
        const d = KM.KrystalDefaultApps;
        for (const key in d.fields)
            d.setValue(d.fields[key].key, defaults[d.fields[key].key] || "");
    }

    function applyWallpapers(wallpapers) {
        if (wallpapers.mode !== undefined)
            KM.KrystalIcons.setWallpaperMode(String(wallpapers.mode));
        if (wallpapers.normal)
            KM.KrystalIcons.setWallpaper("normal", String(wallpapers.normal));
        else
            KM.KrystalIcons.clearWallpaper("normal");
        if (wallpapers.light)
            KM.KrystalIcons.setWallpaper("light", String(wallpapers.light));
        else
            KM.KrystalIcons.clearWallpaper("light");
    }

    function reset() {
        const d = KM.KrystalDockSettings;
        d.enabled = true;
        d.edge = "bottom";
        d.height = 68;
        d.backplateSize = 52;
        d.iconSize = 38;
        d.iconRadius = 15;
        d.spacing = 12;
        d.hoverScale = 1.16;
        d.showTooltips = true;
        d.smartHide = false;
        d.searchBarWidth = 190;
        d.searchBarHeight = 40;

        const p = KM.KrystalPanelTheme;
        p.panelHeight = 34;
        p.pillHeight = 26;
        p.sideMargin = 10;
        p.pillRadius = 12;
        p.controlRadius = 8;
        p.fontSize = 12;
        p.iconSize = 15;
        p.calendarWidth = 680;
        p.calendarHeight = 520;
        p.pillOpacity = 0.30;
        p.edge = "top";
        p.workspaceCount = 10;
        p.showLauncher = true;
        p.showWorkspaces = true;
        p.showCalendar = true;
        p.showTray = true;
        p.showStatus = true;
        p.showCalendarNotifications = true;
        p.showCalendarMedia = true;
        p.panelClockFormat = "ddd d MMM  HH:mm";
        p.calendarClockFormat = "HH:mm";
        p.calendarDateFormat = "dddd, d MMMM yyyy";

        KM.KrystalTheme.mode = "dark";
        KM.KrystalTheme.transparency = true;
        KM.KrystalTheme.transparencyIntensity = 1.0;
        KM.KrystalTheme.accent = "#7cc7f5";
        KM.KrystalAnimations.enabled = true;
        KM.KrystalAnimations.duration = 180;
        KM.KrystalAnimations.blur = true;
        KM.KrystalAnimations.windowRadius = 12;

        const defaults = KM.KrystalDefaultApps;
        defaults.browser = "";
        defaults.terminal = "";
        defaults.files = "";
        defaults.editor = "";
        defaults.imageViewer = "";

        KM.KrystalIcons.setWallpaperMode("crop");
        KM.KrystalIcons.clearWallpaper("normal");
        KM.KrystalIcons.clearWallpaper("light");
    }

    function serialize() {
        const d = KM.KrystalDockSettings;
        const p = KM.KrystalPanelTheme;
        const apps = KM.KrystalDefaultApps;
        return JSON.stringify({
            dock: {
                enabled: d.enabled, edge: d.edge, height: d.height,
                backplateSize: d.backplateSize, iconSize: d.iconSize,
                iconRadius: d.iconRadius, spacing: d.spacing,
                hoverScale: d.hoverScale, showTooltips: d.showTooltips,
                smartHide: d.smartHide,
                searchBarWidth: d.searchBarWidth,
                searchBarHeight: d.searchBarHeight
            },
            panel: {
                panelHeight: p.panelHeight, pillHeight: p.pillHeight,
                sideMargin: p.sideMargin, pillRadius: p.pillRadius,
                controlRadius: p.controlRadius, fontSize: p.fontSize,
                iconSize: p.iconSize, calendarWidth: p.calendarWidth,
                calendarHeight: p.calendarHeight, pillOpacity: p.pillOpacity,
                edge: p.edge, workspaceCount: p.workspaceCount,
                showLauncher: p.showLauncher,
                showWorkspaces: p.showWorkspaces,
                showCalendar: p.showCalendar, showTray: p.showTray,
                showStatus: p.showStatus,
                showCalendarNotifications: p.showCalendarNotifications,
                showCalendarMedia: p.showCalendarMedia,
                panelClockFormat: p.panelClockFormat,
                calendarClockFormat: p.calendarClockFormat,
                calendarDateFormat: p.calendarDateFormat
            },
            appearance: {
                mode: KM.KrystalTheme.mode,
                transparency: KM.KrystalTheme.transparency,
                transparencyIntensity: KM.KrystalTheme.transparencyIntensity,
                accent: String(KM.KrystalTheme.accent),
                animations: KM.KrystalAnimations.enabled,
                animationDuration: KM.KrystalAnimations.duration,
                blur: KM.KrystalAnimations.blur,
                windowRadius: KM.KrystalAnimations.windowRadius
            },
            defaultApps: {
                browser: apps.browser, terminal: apps.terminal,
                files: apps.files, editor: apps.editor,
                imageViewer: apps.imageViewer
            },
            wallpapers: {
                mode: KM.KrystalIcons.wallpaperMode,
                normal: KM.KrystalIcons.wallpaperOverrides.normal || "",
                light: KM.KrystalIcons.wallpaperOverrides.light || ""
            }
        }, null, 2);
    }
}
