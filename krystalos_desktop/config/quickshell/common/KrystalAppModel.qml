// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Installed application model. Applications come from real desktop entries in
// the XDG application directories; nothing is hard-coded or invented here.
// KrystalAppScanner owns the scan process and feeds this shared state.
pragma Singleton

import QtQml
import Quickshell

Singleton {
    id: root

    property var apps: []
    property bool ready: false
    property var collected: []

    function begin() {
        root.collected = [];
        root.apps = [];
        root.ready = false;
    }

    function addLine(line) {
        try {
            const app = JSON.parse(line);
            if (app && app.name && app.desktopFile)
                root.collected.push(app);
        } catch (e) {}
    }

    function finish() {
        // A rescan can overlap a previous one, so never publish the same
        // desktop entry twice even if the scanner emitted it more than once.
        const unique = [];
        const seen = new Set();
        for (const app of root.collected) {
            const key = app.id || app.desktopFile || app.name;
            if (seen.has(key))
                continue;
            seen.add(key);
            unique.push(app);
        }
        unique.sort((a, b) => a.name.localeCompare(b.name));
        root.collected = unique;
        root.apps = unique;
        root.ready = true;
    }

    // gio launch honours the desktop entry's Exec line, field codes,
    // DBusActivatable and Terminal flags instead of guessing at shell syntax.
    function launch(app) {
        if (!app || !app.desktopFile)
            return;
        Quickshell.execDetached({ command: ["gio", "launch", app.desktopFile] });
    }

    // Window classes and desktop-entry basenames do not always match exactly:
    // Firefox reports "firefox" while KDE apps report the reverse-DNS class.
    // Normalise both sides before comparing so the dock can reuse the entry's
    // real name and icon for a running window.
    function normalizeWindowClass(value) {
        let text = String(value || "").trim().toLowerCase();
        const slash = text.lastIndexOf("/");
        if (slash >= 0)
            text = text.slice(slash + 1);
        if (text.endsWith(".desktop"))
            text = text.slice(0, -8);
        return text;
    }

    function matchWindow(appId) {
        const needle = root.normalizeWindowClass(appId);
        if (!needle)
            return null;

        let fuzzy = null;
        for (let i = 0; i < root.apps.length; i++) {
            const app = root.apps[i];
            const desktopId = root.normalizeWindowClass(app.id);
            const startupClass = root.normalizeWindowClass(app.startupWMClass);
            if (desktopId === needle || startupClass === needle)
                return app;

            // Reverse-DNS desktop ids such as org.kde.konsole still have to
            // match a window class of "konsole".
            const tail = desktopId.slice(desktopId.lastIndexOf(".") + 1);
            if (!fuzzy && (tail === needle || desktopId === needle + ".desktop"))
                fuzzy = app;
        }
        return fuzzy;
    }
}
