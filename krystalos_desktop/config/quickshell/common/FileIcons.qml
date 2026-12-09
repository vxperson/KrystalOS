// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Icons used by Krystal Files. KrystalOS ships Breeze, so the icon files are
// referenced directly: the minimal session has no registered QIcon theme and
// Quickshell's theme lookup cannot resolve these names there.
pragma Singleton

import Quickshell

Singleton {
    readonly property string themeRoot: "file:///usr/share/icons/breeze/"

    function path(set, name) {
        return themeRoot + set + "/32/" + name + ".svg";
    }

    function forFile(name, isDir) {
        if (isDir) return path("mimetypes", "inode-directory");

        const lower = String(name || "").toLowerCase();
        const dot = lower.lastIndexOf(".");
        const ext = dot < 0 ? "" : lower.slice(dot + 1);

        switch (ext) {
        case "png":
        case "jpg":
        case "jpeg":
        case "gif":
        case "svg":
        case "webp":
        case "bmp":
        case "ico":
            return path("mimetypes", "image-x-generic");
        case "mp4":
        case "mkv":
        case "webm":
        case "avi":
        case "mov":
        case "ogv":
            return path("mimetypes", "video-x-generic");
        case "mp3":
        case "flac":
        case "ogg":
        case "wav":
        case "m4a":
        case "opus":
            return path("mimetypes", "audio-x-generic");
        case "zip":
        case "tar":
        case "gz":
        case "tgz":
        case "xz":
        case "bz2":
        case "7z":
        case "rar":
        case "zst":
            return path("mimetypes", "package-x-generic");
        case "pdf":
            return path("mimetypes", "application-pdf");
        case "sh":
        case "bash":
        case "zsh":
        case "py":
        case "js":
        case "qml":
        case "rb":
        case "pl":
            return path("mimetypes", "text-x-script");
        case "exe":
        case "bin":
        case "run":
        case "appimage":
        case "desktop":
            return path("mimetypes", "application-x-executable");
        default:
            return path("mimetypes", "text-x-generic");
        }
    }
}
