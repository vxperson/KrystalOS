// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Applications the user pinned to the dock. Entries come from real XDG desktop
// applications or from KrystalOS's own app registry, and persist as one JSON
// object per line. KrystalDockPinsStore owns the file I/O; this singleton is the
// shared state used by Start's context menu and the dock itself.
pragma Singleton

import QtQml
import Quickshell
import qs.common as KM

Singleton {
    id: root

    // krystalos-session isolates XDG_CONFIG_HOME for GTK CSS, so dock pins use the
    // caller's real config home when the session exposes it.
    readonly property string configHome: Quickshell.env("KRYSTALOS_USER_CONFIG_HOME")
        || Quickshell.env("XDG_CONFIG_HOME")
        || (Quickshell.env("HOME") ? Quickshell.env("HOME") + "/.config" : "")
    readonly property string configDir: root.configHome
        ? root.configHome + "/krystalos" : ""
    readonly property string filePath: root.configDir
        ? root.configDir + "/dock-pins.txt" : ""

    property var entries: []
    property var ids: []
    property bool ready: false
    property var collected: []

    signal changed()
    signal storeRequested()

    function keyFor(app) {
        if (!app) return "";
        const id = String(app.id || "");
        if (!id) return "";
        // Native KrystalOS ids can collide with desktop-entry basenames, so keep
        // their keys in a separate namespace.
        return KM.KrystalNativeApps.ids.indexOf(id) >= 0 ? "native:" + id : id;
    }

    function nativeIdFor(app) {
        const id = String((app && app.id) || "");
        return KM.KrystalNativeApps.ids.indexOf(id) >= 0 ? id : "";
    }

    function begin() {
        root.collected = [];
        root.entries = [];
        root.ids = [];
        root.ready = false;
    }

    function addLine(line) {
        try {
            const item = JSON.parse(line);
            if (!item) return;
            const id = String(item.id || "");
            const nativeId = String(item.nativeId || "");
            if (!id || (!nativeId && !item.desktopFile)) return;
            root.collected.push({
                id: id,
                label: String(item.label || id),
                icon: String(item.icon || ""),
                desktopId: nativeId ? "" : String(item.desktopId || id),
                desktopFile: nativeId ? "" : String(item.desktopFile),
                nativeId: nativeId,
                menu: ""
            });
        } catch (e) {}
    }

    function finish() {
        const unique = [];
        const seen = new Set();
        for (const item of root.collected) {
            if (seen.has(item.id))
                continue;
            seen.add(item.id);
            unique.push(item);
        }
        root.collected = unique;
        root.entries = unique;
        root.ids = unique.map(item => item.id);
        root.ready = true;
        root.changed();
    }

    function isPinned(app) {
        const key = root.keyFor(app);
        return !!key && root.ids.indexOf(key) >= 0;
    }

    function pin(app) {
        const key = root.keyFor(app);
        if (!key || root.isPinned(app)) return false;
        const nativeId = root.nativeIdFor(app);
        const desktopFile = nativeId ? "" : String((app && app.desktopFile) || "");
        if (!nativeId && !desktopFile) return false;

        const entry = {
            id: key,
            label: String((app && (app.name || app.label)) || key),
            icon: String((app && app.icon) || ""),
            desktopId: nativeId ? "" : String((app && app.id) || ""),
            desktopFile: desktopFile,
            nativeId: nativeId,
            menu: ""
        };
        const next = root.entries.concat([entry]);
        root.entries = next;
        root.ids = next.map(item => item.id);
        root.ready = true;
        root.changed();
        root.storeRequested();
        return true;
    }

    function unpin(app) {
        const key = root.keyFor(app);
        if (!key || root.ids.indexOf(key) < 0) return false;
        const next = root.entries.filter(item => item.id !== key);
        root.entries = next;
        root.ids = next.map(item => item.id);
        root.changed();
        root.storeRequested();
        return true;
    }

    function toggle(app) {
        return root.isPinned(app) ? root.unpin(app) : root.pin(app);
    }

    function serialize() {
        const lines = root.entries.map(item => JSON.stringify({
            id: item.id,
            label: item.label,
            icon: item.icon,
            desktopId: item.desktopId,
            desktopFile: item.desktopFile,
            nativeId: item.nativeId
        }));
        return lines.length ? lines.join("\n") + "\n" : "";
    }

    Component.onCompleted: {
        if (root.configDir)
            Quickshell.execDetached({ command: ["mkdir", "-p", root.configDir] });
    }
}
