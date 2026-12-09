// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Default application preferences. Empty means "system default"; Krystal
// Settings exposes the installed desktop entries as choices.
pragma Singleton

import Quickshell

Singleton {
    id: root

    property string browser: ""
    property string terminal: ""
    property string files: ""
    property string editor: ""
    property string imageViewer: ""

    readonly property var fields: [
        { key: "browser", label: "Web browser", description: "Used for web links" },
        { key: "terminal", label: "Terminal", description: "Used for shell actions" },
        { key: "files", label: "File manager", description: "Used for folders" },
        { key: "editor", label: "Text editor", description: "Used for text files" },
        { key: "imageViewer", label: "Image viewer", description: "Used for pictures" }
    ]

    function value(key) {
        return String(root[key] || "");
    }

    function setValue(key, value) {
        if (key === "browser" || key === "terminal" || key === "files"
                || key === "editor" || key === "imageViewer")
            root[key] = String(value || "");
    }
}
