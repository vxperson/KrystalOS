// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Real recently-used files from the XDG bookmark list. Start's Recommended
// section reads this model; it never invents documents or apps. KrystalRecentScanner
// owns the file read and publishes the parsed rows here.
pragma Singleton

import QtQml
import Quickshell
import qs.common as KM

Singleton {
    id: root

    property var files: []
    property bool ready: false
    property var collected: []

    function begin() {
        root.collected = [];
        root.files = [];
        root.ready = false;
    }

    function addLine(line) {
        try {
            const item = JSON.parse(line);
            if (item && item.path && item.name)
                root.collected.push(item);
        } catch (e) {}
    }

    function finish() {
        const sorted = root.collected.slice().sort(
            (a, b) => (b.visited || 0) - (a.visited || 0)
        );
        const unique = [];
        const seen = new Set();
        for (const item of sorted) {
            if (seen.has(item.path))
                continue;
            seen.add(item.path);
            unique.push({
                path: item.path,
                name: item.name,
                visited: item.visited || 0
            });
            // Two rows of two real recommendations fit the fixed Start panel.
            if (unique.length >= 4)
                break;
        }
        root.collected = unique;
        root.files = unique;
        root.ready = true;
    }

    // Supported paths stay inside Krystal Viewer; everything else keeps going
    // through xdg-open, exactly like Krystal Files.
    function launch(path, screen) {
        if (!path)
            return false;
        const target = screen || (Quickshell.screens.length
            ? Quickshell.screens[0] : null);
        if (KM.Viewer.open(path, target))
            return true;
        Quickshell.execDetached({ command: ["/usr/bin/xdg-open", path] });
        return true;
    }
}
