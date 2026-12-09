// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Wallpaper section modelled on the cyan1de settings page: a large preview,
// a library of images from ~/Pictures and the bundled artwork, scaling and a
// custom path. Selecting an image applies it immediately.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common as KM

Column {
    id: root

    readonly property string bundledDir: Quickshell.shellPath("../wallpapers")
    readonly property string picturesDir: (Quickshell.env("HOME") || "") + "/Pictures"
    property var wallpapers: []
    property bool scanning: false
    readonly property string target: KM.KrystalTheme.light ? "light" : "normal"

    width: parent ? parent.width : 0
    spacing: 12

    readonly property var overrides: KM.KrystalIcons.wallpaperOverrides
    readonly property string currentPath: root.overrides[root.target]
        || KM.KrystalIcons.wallpaper(root.target)
    readonly property bool hasOverride:
        !!(root.overrides[root.target] || "")

    function sourceFor(path) {
        const p = String(path || "");
        if (p === "")
            return "";
        return p.startsWith("file://") ? p : "file://" + p;
    }

    function labelFor(path) {
        const base = String(path).split("/").pop() || String(path);
        if (String(path).indexOf(root.bundledDir) === 0) {
            if (base.indexOf("krystalwallpaper_dark") === 0)
                return "Krystal Dark";
            if (base.indexOf("krystalwallpaper_light") === 0)
                return "Krystal Light";
            return base.replace("krystalwallpaper_", "")
                .replace(/\.(jpg|jpeg|png|webp)$/i, "")
                .replace(/_/g, " ");
        }
        return base;
    }

    function addWallpaper(path) {
        if (!path || path.length === 0)
            return;
        for (let i = 0; i < root.wallpapers.length; i++) {
            if (root.wallpapers[i].path === path)
                return;
        }
        const next = root.wallpapers.slice();
        next.push({ path: path, label: root.labelFor(path) });
        root.wallpapers = next;
    }

    function selectWallpaper(path) {
        if (!path || String(path).trim().length === 0)
            return;
        // One wallpaper for both appearance modes.
        KM.KrystalIcons.setWallpaper("normal", String(path).trim());
        KM.KrystalIcons.setWallpaper("light", String(path).trim());
        KM.KrystalSettings.save();
    }

    function clearWallpaper() {
        KM.KrystalIcons.clearWallpaper("normal");
        KM.KrystalIcons.clearWallpaper("light");
        KM.KrystalSettings.save();
    }

    function rescan() {
        root.wallpapers = [];
        root.scanning = true;
        scan.running = false;
        scan.running = true;
    }

    Component.onCompleted: root.rescan()

    Process {
        id: scan
        command: [
            "bash", "-c",
            "for d in \"$@\"; do [ -d \"$d\" ] && find \"$d\" -maxdepth 2 -type f "
                + "\\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' "
                + "-o -iname '*.webp' \\) -print; done",
            "_", root.picturesDir, root.bundledDir
        ]
        running: false

        stdout: SplitParser {
            onRead: line => root.addWallpaper(line.trim())
        }

        onExited: root.scanning = false
    }

    // Current wallpaper preview.
    Rectangle {
        width: parent.width
        height: 228
        radius: 12
        color: KM.Palette.controlHover
        border {
            width: 1
            color: KM.Palette.pillBorder
        }
        clip: true

        Image {
            anchors.fill: parent
            source: root.sourceFor(root.currentPath)
            fillMode: KM.KrystalIcons.wallpaperMode === "fit"
                ? Image.PreserveAspectFit
                : (KM.KrystalIcons.wallpaperMode === "stretch"
                    ? Image.Stretch : Image.PreserveAspectCrop)
            asynchronous: true
            cache: false
            smooth: true
        }

        Text {
            anchors.centerIn: parent
            visible: root.currentPath === ""
            text: "No wallpaper selected"
            color: KM.Palette.foreground
            opacity: 0.5
            font.pixelSize: 12
        }

        Rectangle {
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
            }
            height: 32
            color: "#aa10151c"

            Text {
                anchors {
                    left: parent.left
                    leftMargin: 12
                    right: parent.right
                    rightMargin: 12
                    verticalCenter: parent.verticalCenter
                }
                text: root.hasOverride
                    ? String(root.overrides[root.target])
                    : "Bundled default · " + root.labelFor(root.currentPath)
                color: "#e6edf3"
                font.pixelSize: 10
                elide: Text.ElideMiddle
            }
        }
    }

    Rectangle {
        width: parent.width
        height: 46
        radius: 8
        color: KM.Palette.glass ? "transparent" : KM.Palette.surface
        border {
            width: 1
            color: KM.Palette.pillBorder
        }

        Row {
            anchors.fill: parent
            anchors.margins: 8
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Scaling"
                color: KM.Palette.foreground
                font.pixelSize: 11
            }

            KM.KrystalSettingsSegmented {
                anchors.verticalCenter: parent.verticalCenter
                options: [
                    { label: "Crop", value: "crop" },
                    { label: "Fit", value: "fit" },
                    { label: "Stretch", value: "stretch" }
                ]
                value: KM.KrystalIcons.wallpaperMode
                onSelected: value => {
                    KM.KrystalIcons.setWallpaperMode(value);
                    KM.KrystalSettings.save();
                }
            }

            Item {
                width: Math.max(0, parent.width - 90 - 220 - 260)
                height: 1
            }

            KM.KrystalSettingsButton {
                anchors.verticalCenter: parent.verticalCenter
                label: "Use default"
                onClicked: root.clearWallpaper()
            }

            KM.KrystalSettingsButton {
                anchors.verticalCenter: parent.verticalCenter
                label: "Pictures folder"
                onClicked: Quickshell.execDetached({
                    command: ["xdg-open", root.picturesDir]
                })
            }
        }
    }

    KM.KrystalSettingsSection {
        title: "Library"
        subtitle: root.wallpapers.length + " image"
            + (root.wallpapers.length === 1 ? "" : "s")
            + " in ~/Pictures and the KrystalOS collection"

        Flickable {
            width: parent.width
            height: 100
            contentWidth: wallpaperRow.implicitWidth
            contentHeight: wallpaperRow.height
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Row {
                id: wallpaperRow
                height: 94
                spacing: 10

                Repeater {
                    model: root.wallpapers

                    Rectangle {
                        id: tile
                        required property int index
                        readonly property var item: root.wallpapers[index] || ({})

                        width: 152
                        height: 94
                        radius: 9
                        color: KM.Palette.controlHover
                        border {
                            width: root.currentPath === tile.item.path ? 2 : 1
                            color: root.currentPath === tile.item.path
                                ? KM.Palette.accent : KM.Palette.pillBorder
                        }
                        clip: true

                        Image {
                            anchors.fill: parent
                            source: root.sourceFor(tile.item.path)
                            sourceSize.width: 304
                            sourceSize.height: 188
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                            cache: true
                            smooth: true
                        }

                        Rectangle {
                            anchors {
                                left: parent.left
                                right: parent.right
                                bottom: parent.bottom
                            }
                            height: 22
                            color: "#bb10151c"

                            Text {
                                anchors {
                                    fill: parent
                                    leftMargin: 6
                                    rightMargin: 6
                                }
                                verticalAlignment: Text.AlignVCenter
                                text: tile.item.label
                                color: "#e6edf3"
                                font.pixelSize: 9
                                elide: Text.ElideMiddle
                            }
                        }

                        Rectangle {
                            visible: root.currentPath === tile.item.path
                            anchors {
                                top: parent.top
                                right: parent.right
                                margins: 5
                            }
                            width: 18
                            height: 18
                            radius: 9
                            color: KM.Palette.accent

                            Text {
                                anchors.centerIn: parent
                                text: "✓"
                                color: KM.Palette.surface
                                font.pixelSize: 10
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.selectWallpaper(tile.item.path)
                        }
                    }
                }
            }
        }

        Text {
            width: parent.width
            visible: root.wallpapers.length === 0
            text: root.scanning ? "Looking for images…"
                : "No images found in ~/Pictures. Add some or use a custom path."
            color: KM.Palette.foreground
            opacity: 0.45
            font.pixelSize: 10
        }
    }

    KM.KrystalSettingsSection {
        title: "Custom path"

        Row {
            width: parent.width
            spacing: 10

            Rectangle {
                width: Math.max(120, parent.width - setButton.width - 10)
                height: 32
                radius: 8
                color: KM.Palette.controlHover
                border {
                    width: 1
                    color: pathInput.activeFocus
                        ? KM.Palette.accent : KM.Palette.pillBorder
                }

                TextInput {
                    id: pathInput
                    anchors {
                        fill: parent
                        leftMargin: 9
                        rightMargin: 9
                    }
                    verticalAlignment: TextInput.AlignVCenter
                    color: KM.Palette.foreground
                    font.pixelSize: 10
                    selectByMouse: true
                    clip: true
                    text: root.hasOverride
                        ? String(root.overrides[root.target])
                        : ""

                    onEditingFinished: {
                        const v = text.trim();
                        if (v.length > 0)
                            root.selectWallpaper(v);
                    }
                }

                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 9
                        verticalCenter: parent.verticalCenter
                    }
                    text: "~/Pictures/wallpaper.png"
                    color: KM.Palette.foreground
                    opacity: 0.35
                    font.pixelSize: 10
                    visible: pathInput.text.length === 0
                }
            }

            KM.KrystalSettingsButton {
                id: setButton
                label: "Set wallpaper"
                onClicked: root.selectWallpaper(pathInput.text)
            }
        }
    }
}
