// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Reads the freedesktop recently-used.xbel bookmark list and feeds
// KrystalRecentModel. This is a normal Scope rather than a singleton because
// Quickshell does not start I/O children that live inside a pragma Singleton.
import QtQml
import Quickshell
import Quickshell.Io
import qs.common as KM

Scope {
    id: root

    readonly property string dataHome: Quickshell.env("XDG_DATA_HOME") || ""
    readonly property string home: Quickshell.env("HOME") || ""
    readonly property string recentPath: root.dataHome
        ? root.dataHome + "/recently-used.xbel"
        : (root.home ? root.home + "/.local/share/recently-used.xbel" : "")

    function decode(value) {
        return String(value || "")
            .replace(/&amp;/g, "&")
            .replace(/&lt;/g, "<")
            .replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"")
            .replace(/&apos;/g, "'")
            .replace(/&#39;/g, "'");
    }

    FileView {
        id: recentFile
        path: root.recentPath

        onLoaded: {
            KM.KrystalRecentModel.begin();
            const text = recentFile.text();
            const pattern =
                /<bookmark\s+href="([^"]+)"[^>]*visited="([^"]+)"/g;
            let match = pattern.exec(text);
            while (match !== null) {
                let path = root.decode(match[1]).replace(/^file:\/\//, "");
                try {
                    path = decodeURIComponent(path);
                } catch (e) {}
                if (path) {
                    const parts = path.split("/");
                    KM.KrystalRecentModel.addLine(JSON.stringify({
                        path: path,
                        name: parts[parts.length - 1] || path,
                        visited: Date.parse(match[2]) || 0
                    }));
                }
                match = pattern.exec(text);
            }
            KM.KrystalRecentModel.finish();
        }

        onLoadFailed: KM.KrystalRecentModel.finish()
    }
}
