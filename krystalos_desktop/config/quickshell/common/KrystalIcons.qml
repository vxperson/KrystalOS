// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Default KrystalOS artwork. One registry keeps shell icons, native app icons and
// wallpapers in one place so the future Settings app can replace them without
// touching individual views.
pragma Singleton

import Quickshell

Singleton {
    id: root

    // Settings can assign these at runtime. Values may be absolute paths, file
    // URLs, or Quickshell.shellPath() results.
    property var iconOverrides: ({})
    property var wallpaperOverrides: ({})
    // Crop is the desktop default; Settings can switch to fit or stretch.
    property string wallpaperMode: "crop"

    readonly property var defaultIcons: ({
        start: "krystaloslogo.png",
        search: "krystalsearch.png",
        dashboard: "krystaldashboard.png",
        terminal: "krystalterminal.png",
        calculator: "krystalcalculator.png",
        files: "krystalfiles.png",
        viewer: "krystalviewer.png",
        settings: "krystalsettings.png",
        store: "krystalstore.png"
    })

    readonly property var desktopIcons: ({
        "krystalos.desktop": "start",
        "krystalterminal.desktop": "terminal",
        "krystalcalculator.desktop": "calculator",
        "krystalfiles.desktop": "files",
        "krystalviewer.desktop": "viewer",
        "krystalsettings.desktop": "settings",
        "krystalstore.desktop": "store"
    })

    function setIcon(name, source) {
        const next = {};
        for (const key in root.iconOverrides)
            next[key] = root.iconOverrides[key];
        next[name] = source;
        root.iconOverrides = next;
    }

    function setWallpaper(mode, source) {
        const next = {};
        for (const key in root.wallpaperOverrides)
            next[key] = root.wallpaperOverrides[key];
        next[mode] = source;
        root.wallpaperOverrides = next;
    }

    function setWallpaperMode(mode) {
        root.wallpaperMode = (mode === "fit" || mode === "stretch") ? mode : "crop";
    }

    function clearWallpaper(mode) {
        const next = {};
        for (const key in root.wallpaperOverrides) {
            if (key !== mode)
                next[key] = root.wallpaperOverrides[key];
        }
        root.wallpaperOverrides = next;
    }

    function path(name) {
        if (!name)
            return "";
        const override = root.iconOverrides[name];
        if (override)
            return String(override);
        const file = root.defaultIcons[name];
        return file ? Quickshell.shellPath("../icons/" + file) : "";
    }

    function appIcon(desktopId) {
        if (!desktopId)
            return "";
        return root.path(root.desktopIcons[String(desktopId).toLowerCase()] || "");
    }

    function wallpaper(mode) {
        const selected = mode || (Quickshell.env("KRYSTALOS_MODE") === "light" ? "light" : "normal");
        const override = root.wallpaperOverrides[selected];
        if (override)
            return String(override);
        const file = selected === "light"
            ? "krystalwallpaper_light.jpg"
            : "krystalwallpaper_dark.jpg";
        return Quickshell.shellPath("../wallpapers/" + file);
    }
}
