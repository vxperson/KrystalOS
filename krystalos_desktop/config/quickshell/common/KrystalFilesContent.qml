// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// File browser state and UI shared by Krystal Files' layer-shell and
// KWin-managed windows. `window` is either base component.
import Quickshell
import Quickshell.Io
import QtQuick
import QtQml
import qs.common as KM

Item {
    id: content

    property var window: null
    readonly property alias surfaceItem: surface
    readonly property alias pinnedSection: pinnedSection
    readonly property alias drivesSection: drivesSection
    readonly property alias listingPanel: listingPanel

    readonly property string homePath: String(Quickshell.env("HOME") || "/")

    // Left sidebar contents. Pinned folders are always present; drives are
    // discovered from the usual removable-media mount points below.
    readonly property var pinnedPaths: [
        { name: "Home", path: content.homePath, icon: "⌂", iconSet: "places", iconName: "user-home" },
        { name: "Desktop", path: content.homePath + "/Desktop", icon: "▣", iconSet: "places", iconName: "desktop" },
        { name: "Documents", path: content.homePath + "/Documents", icon: "▤", iconSet: "places", iconName: "folder-documents" },
        { name: "Downloads", path: content.homePath + "/Downloads", icon: "↓", iconSet: "places", iconName: "folder-download" },
        { name: "Pictures", path: content.homePath + "/Pictures", icon: "▧", iconSet: "places", iconName: "folder-pictures" },
        { name: "Music", path: content.homePath + "/Music", icon: "♫", iconSet: "places", iconName: "folder-music" },
        { name: "Videos", path: content.homePath + "/Videos", icon: "▶", iconSet: "places", iconName: "folder-videos" }
    ]
    property var drives: [
        { name: "Root", path: "/", icon: "◉", iconSet: "places", iconName: "folder-remote" }
    ]

    property string currentPath: homePath
    property var entries: []
    property string searchText: ""
    readonly property bool searchActive: String(content.searchText || "").trim().length > 0
    property bool searching: false
    // Search results are already filtered recursively by find(1).
    readonly property var visibleEntries: content.entries
    property int selectedIndex: -1
    property string errorText: ""
    property string noticeText: ""
    property string noticePending: ""
    // Staged file/folder for Ctrl+V and the Paste menu action. Text clipboard
    // still receives the same path so external apps can paste it as text.
    property string clipboardPath: ""

    function normalizePath(value) {
        let path = String(value || "").trim();
        if (!path) return content.homePath;
        if (path === "~" || path.startsWith("~/")) {
            path = content.homePath + path.slice(1);
        } else if (!path.startsWith("/")) {
            path = content.homePath + "/" + path;
        }
        path = path.replace(/\/+/g, "/").replace(/\/+$/, "");
        return path || "/";
    }

    function joinPath(base, name) {
        return base === "/" ? "/" + name : base + "/" + name;
    }

    function parentPath(path) {
        if (path === "/") return "/";
        const trimmed = path.replace(/\/+$/, "");
        const parent = trimmed.replace(/\/[^/]*$/, "");
        return parent || "/";
    }

    function formatSize(bytes) {
        if (!isFinite(bytes) || bytes <= 0) return "";
        const units = ["B", "K", "M", "G", "T"];
        let value = bytes;
        let unit = 0;
        while (value >= 1024 && unit < units.length - 1) {
            value /= 1024;
            unit++;
        }
        return (unit === 0 ? String(Math.round(value)) : value.toFixed(1))
            + units[unit];
    }

    function buildDriveCommand() {
        return [
            "/usr/bin/find", "/media", "/mnt",
            "/run/media/" + String(Quickshell.env("USER") || ""),
            "-mindepth", "1", "-maxdepth", "1", "-printf", "%p\n"
        ];
    }

    function buildListingCommand(path) {
        return [
            "/usr/bin/find",
            path,
            "-mindepth", "1",
            "-maxdepth", "1",
            "-printf", "%y\t%s\t%f\n"
        ];
    }

    function buildSearchCommand(value) {
        const query = String(value || "").trim();
        const pattern = "*" + query.replace(/([\[\]?*])/g, "\\$1") + "*";
        return [
            "/usr/bin/timeout", "15",
            "/usr/bin/find", "/",
            "(", "-path", "/proc", "-o", "-path", "/sys",
            "-o", "-path", "/dev", "-o", "-path", "/run", ")",
            "-prune", "-o",
            "-iname", pattern,
            "-printf", "%y\t%s\t%p\n"
        ];
    }

    function parseDrives(raw) {
        const items = [{
            name: "Root", path: "/", icon: "◉",
            iconSet: "places", iconName: "folder-remote"
        }];
        const seen = { "/": true };
        for (const line of String(raw || "").split("\n")) {
            const path = line.trim();
            if (!path.startsWith("/") || seen[path]) continue;
            seen[path] = true;
            const name = path.replace(/\/+$/, "").split("/").pop();
            items.push({
                name: name || path,
                path: path,
                icon: "▣",
                iconSet: "places",
                iconName: "folder"
            });
        }
        content.drives = items.slice(0, 12);
    }

    // Reparse the whole collector on each chunk: find's output is small for a
    // single directory and StdioCollector already keeps the complete buffer.
    function parseListing(raw) {
        const items = [];
        const lines = String(raw || "").split("\n");
        for (const line of lines) {
            if (!line) continue;
            const fields = line.split("\t");
            if (fields.length < 3) continue;
            const name = fields.slice(2).join("\t");
            if (!name) continue;
            items.push({
                name: name,
                isDir: fields[0] === "d",
                size: Number(fields[1]) || 0,
                path: joinPath(content.currentPath, name)
            });
        }

        items.sort((a, b) => {
            if (a.isDir !== b.isDir) return a.isDir ? -1 : 1;
            const left = a.name.toLowerCase();
            const right = b.name.toLowerCase();
            return left < right ? -1 : left > right ? 1 : 0;
        });

        content.entries = items.slice(0, 5000);
        if (content.selectedIndex >= content.visibleEntries.length) content.selectedIndex = -1;
    }

    function parseSearch(raw) {
        const items = [];
        for (const line of String(raw || "").split("\n")) {
            if (!line) continue;
            const fields = line.split("\t");
            if (fields.length < 3) continue;
            const path = fields.slice(2).join("\t");
            if (!path.startsWith("/")) continue;
            const trimmed = path.replace(/\/+$/, "");
            const name = trimmed.split("/").pop() || path;
            items.push({
                name: name,
                path: path,
                isDir: fields[0] === "d",
                size: Number(fields[1]) || 0
            });
        }

        items.sort((a, b) => {
            if (a.isDir !== b.isDir) return a.isDir ? -1 : 1;
            const left = a.path.toLowerCase();
            const right = b.path.toLowerCase();
            return left < right ? -1 : left > right ? 1 : 0;
        });

        content.entries = items.slice(0, 5000);
        if (content.selectedIndex >= content.entries.length) content.selectedIndex = -1;
    }

    function startSearch() {
        const query = String(content.searchText || "").trim();
        if (!query) {
            content.refreshListing();
            return;
        }
        content.searching = true;
        search.running = false;
        search.exec(content.buildSearchCommand(query));
    }

    function refreshListing() {
        searchTimer.stop();
        search.running = false;
        content.searching = false;
        listing.running = false;
        listing.exec(content.buildListingCommand(content.currentPath));
    }

    function setSearch(value) {
        content.searchText = String(value || "");
        content.selectedIndex = -1;
        content.entries = [];
        searchTimer.restart();
    }

    function clearSearch() {
        if (searchInput && searchInput.text !== "") searchInput.text = "";
        if (content.searchText !== "") {
            content.searchText = "";
            content.selectedIndex = -1;
            content.entries = [];
            searchTimer.restart();
        }
    }

    function openPath(value) {
        const next = normalizePath(value);
        content.currentPath = next;
        content.selectedIndex = -1;
        content.errorText = "";
        if (searchInput && searchInput.text !== "") searchInput.text = "";
        content.searchText = "";
        content.entries = [];
        if (pathInput) pathInput.text = next;
        content.refreshListing();
        if (keySink) keySink.forceActiveFocus();
    }

    function refresh() {
        openPath(content.currentPath);
        driveScan.exec(buildDriveCommand());
    }

    function launchExternal(path) {
        opener.exec(["/usr/bin/xdg-open", path]);
    }

    function launch(path) {
        // Supported files stay inside KrystalOS instead of being handed to an
        // arbitrary desktop default app. Unknown types keep using xdg-open.
        if (KM.Viewer.open(
            path, window && window.screen ? window.screen : null
        )) return;
        content.launchExternal(path);
    }

    function isArchive(name) {
        return /\.(zip|tar|tgz|tar\.gz|tar\.bz2|tar\.xz|txz|tbz2|gz|bz2|xz|7z|rar|zst)$/
            .test(String(name || "").toLowerCase());
    }

    function compress(path) {
        const trimmed = String(path || "").replace(/\/+$/, "");
        if (!trimmed || trimmed === "/") return;
        const base = trimmed.split("/").pop();
        const parent = content.parentPath(trimmed);
        const target = trimmed + ".zip";
        content.errorText = "";
        content.noticePending = "Compressed to " + base + ".zip";
        archiveJob.exec([
            "/usr/bin/bsdtar", "-a", "-cf", target, "-C", parent, base
        ]);
    }

    function extract(path) {
        const trimmed = String(path || "").replace(/\/+$/, "");
        if (!trimmed) return;
        const base = trimmed.split("/").pop();
        const parent = content.parentPath(trimmed);
        content.errorText = "";
        content.noticePending = "Extracted " + base + " here";
        archiveJob.exec([
            "/usr/bin/bsdtar", "-xf", trimmed, "-C", parent
        ]);
    }

    function trashInfoPath(path) {
        return String(path || "")
            .replace(/%/g, "%25")
            .replace(/#/g, "%23")
            .replace(/\?/g, "%3F")
            .replace(/ /g, "%20");
    }

    function isSameOrBelow(path, ancestor) {
        const child = String(path || "").replace(/\/+$/, "") || "/";
        const parent = String(ancestor || "").replace(/\/+$/, "") || "/";
        if (child === parent) return true;
        if (parent === "/") return child.startsWith("/");
        return child.startsWith(parent + "/");
    }

    function copyItem(path) {
        const trimmed = String(path || "").replace(/\/+$/, "");
        if (!trimmed || trimmed === "/") {
            content.errorText = "Cannot copy the root folder";
            return;
        }
        content.clipboardPath = trimmed;
        Quickshell.clipboardText = trimmed;
        content.errorText = "";
        content.noticeText = "Copied " + (trimmed.split("/").pop() || trimmed);
        noticeTimer.restart();
    }

    function paste() {
        const source = content.clipboardPath;
        if (!source) {
            content.errorText = "Nothing to paste";
            return;
        }
        const parent = content.currentPath;
        const base = source.split("/").pop() || source;
        if (content.isSameOrBelow(parent, source)) {
            content.errorText = "Cannot paste a folder into itself";
            return;
        }
        content.errorText = "";
        content.noticePending = "Pasted " + base + " here";
        fileJob.exec([
            "/usr/bin/bash", "-c",
            'dest="$1/$2"; if [ -e "$dest" ]; then '
                + 'echo "Destination already exists" >&2; exit 1; fi; '
                + '/usr/bin/cp -a -- "$0" "$dest"',
            source, parent, base
        ]);
    }

    function remove(path) {
        const trimmed = String(path || "").replace(/\/+$/, "");
        if (!trimmed || trimmed === "/") {
            content.errorText = "Cannot delete the root folder";
            return;
        }
        const base = trimmed.split("/").pop() || trimmed;
        const dataHome = String(Quickshell.env("XDG_DATA_HOME") || "");
        const trashRoot = (dataHome || content.homePath + "/.local/share")
            + "/Trash";
        if (content.clipboardPath === trimmed) content.clipboardPath = "";
        content.selectedIndex = -1;
        content.errorText = "";
        content.noticePending = "Moved " + base + " to Trash";
        fileJob.exec([
            "/usr/bin/bash", "-c",
            [
                'trash="$0"; source="$1"; name="$2"; encoded="$3"; date="$4"',
                'mkdir -p "$trash/files" "$trash/info" || exit 1',
                'target="$trash/files/$name"; n=1',
                'while [ -e "$target" ]; do '
                    + 'target="$trash/files/$name.$n"; n=$((n + 1)); done',
                'mv -- "$source" "$target" || exit 1',
                'base=$(basename "$target")',
                'printf \'[Trash Info]\\nPath=%s\\nDeletionDate=%s\\n\' '
                    + '"$encoded" "$date" > "$trash/info/$base.trashinfo" || exit 1'
            ].join("; "),
            trashRoot, trimmed, base,
            content.trashInfoPath(trimmed),
            new Date().toISOString().slice(0, 19)
        ]);
    }

    function reloadAfterChange() {
        if (content.searchActive) {
            content.startSearch();
            return;
        }
        listing.running = false;
        listing.exec(content.buildListingCommand(content.currentPath));
    }

    function activate(index) {
        if (index < 0 || index >= content.visibleEntries.length) return;
        content.selectedIndex = index;
        const entry = content.visibleEntries[index];
        if (entry.isDir) content.openPath(entry.path);
        else content.launch(entry.path);
    }

    function moveSelection(delta) {
        if (!content.visibleEntries.length) {
            content.selectedIndex = -1;
            return;
        }
        const current = content.selectedIndex < 0
            ? (delta > 0 ? -1 : 0)
            : content.selectedIndex;
        content.selectedIndex = Math.max(
            0, Math.min(content.visibleEntries.length - 1, current + delta)
        );
    }

    function showLinkMenu(px, py, path, name, reorderable) {
        contextMenu.showLink(px, py, path, name, reorderable);
    }

    Component.onCompleted: {
        console.log("[KrystalOS] file explorer created");
        content.openPath(content.currentPath);
        driveScan.exec(buildDriveCommand());
        keySink.forceActiveFocus();
    }

    Component.onDestruction: {
        listing.running = false;
        search.running = false;
        opener.running = false;
        archiveJob.running = false;
        fileJob.running = false;
        driveScan.running = false;
    }

    Connections {
        target: window
        function onIsClosedChanged() {
            if (!window.isClosed) {
                // Restored from Start: reload the directory the user left.
                content.refresh();
                if (keySink) keySink.forceActiveFocus();
                return;
            }
            listing.running = false;
            search.running = false;
            opener.running = false;
            archiveJob.running = false;
            fileJob.running = false;
            driveScan.running = false;
            console.log("[KrystalOS] file explorer closed");
        }
    }

    // Debounce typing so a recursive find starts once the query settles.
    Timer {
        id: searchTimer
        interval: 180
        onTriggered: content.startSearch()
    }

    Process {
        id: listing
        command: content.buildListingCommand(content.currentPath)
        environment: ({ "LC_ALL": "C" })

        stdout: StdioCollector {
            waitForEnd: false
            onDataChanged: content.parseListing(this.text)
        }
        stderr: StdioCollector {
            waitForEnd: false
            onDataChanged: {
                const message = String(this.text || "").trim();
                content.errorText = message ? message.split("\n")[0] : "";
            }
        }
    }

    Process {
        id: search
        environment: ({ "LC_ALL": "C" })

        stdout: StdioCollector {
            waitForEnd: false
            onDataChanged: content.parseSearch(this.text)
        }
        stderr: StdioCollector { waitForEnd: false }
        onExited: content.searching = false
    }

    Process {
        id: opener
        environment: ({ "XDG_CURRENT_DESKTOP": "KrystalOS" })

        stdout: StdioCollector { waitForEnd: false }
        stderr: StdioCollector { waitForEnd: false }
        onExited: function(exitCode) {
            if (exitCode !== 0) {
                console.log("[KrystalOS] file explorer failed to open an item");
            }
        }
    }

    Process {
        id: archiveJob
        environment: ({ "LC_ALL": "C" })

        stdout: StdioCollector { waitForEnd: false }
        stderr: StdioCollector {
            waitForEnd: false
            onDataChanged: {
                const message = String(this.text || "").trim();
                content.errorText = message ? message.split("\n")[0] : "";
            }
        }
        onExited: function(exitCode) {
            if (exitCode === 0) {
                content.noticeText = content.noticePending;
                noticeTimer.restart();
                content.reloadAfterChange();
            } else {
                content.noticePending = "";
            }
        }
    }

    Process {
        id: fileJob
        environment: ({ "LC_ALL": "C" })

        stdout: StdioCollector { waitForEnd: false }
        stderr: StdioCollector {
            waitForEnd: false
            onDataChanged: {
                const message = String(this.text || "").trim();
                content.errorText = message ? message.split("\n")[0] : "";
            }
        }
        onExited: function(exitCode) {
            if (exitCode === 0) {
                content.noticeText = content.noticePending;
                noticeTimer.restart();
                content.reloadAfterChange();
            } else {
                content.noticePending = "";
            }
        }
    }

    Timer {
        id: noticeTimer
        interval: 4000
        onTriggered: content.noticeText = ""
    }

    // Removable drives show up under these standard mount roots. find(1)
    // reports missing roots on stderr, which is intentionally ignored.
    Process {
        id: driveScan
        command: content.buildDriveCommand()
        environment: ({ "LC_ALL": "C" })

        stdout: StdioCollector {
            waitForEnd: false
            onDataChanged: content.parseDrives(this.text)
        }
        stderr: StdioCollector { waitForEnd: false }
    }

    Item {
        id: surface
        anchors.fill: parent
        transformOrigin: Item.Center
        scale: window.windowScale
        opacity: window.windowOpacity

        // The glass region uses the same rounding as the visible frame.
        property int radius: window.nativeDecorations ? 0
            : (window.maximized ? 0 : KM.Metrics.radius)

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: surface.radius
            color: KM.Palette.glass ? KM.Palette.glassTint : KM.Palette.surface
            border {
                width: 1
                color: KM.Palette.border
            }
        }

        Item {
            id: titleStrip
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
            }
            height: KM.Metrics.barHeight
        }

        KM.KrystalIcon {
            id: titleIcon
            visible: !window.nativeDecorations
            anchors {
                left: parent.left
                leftMargin: KM.Metrics.spaceMd
                verticalCenter: titleStrip.verticalCenter
            }
            name: "files"
            size: 26
        }

        Text {
            visible: !window.nativeDecorations
            anchors {
                left: titleIcon.right
                leftMargin: KM.Metrics.spaceSm
                verticalCenter: titleStrip.verticalCenter
            }
            text: "Krystal Files"
            color: KM.Palette.foreground
            font {
                pixelSize: 13
                bold: true
            }
        }

        WindowControls {
            visible: !window.nativeDecorations
            anchors {
                right: parent.right
                rightMargin: KM.Metrics.spaceSm
                verticalCenter: titleStrip.verticalCenter
            }
            maximized: window.maximized
            foreground: KM.Palette.foreground

            onCloseRequested: window.requestClose()
            onMinimizeRequested: {
                window.toggleMinimize();
                if (!window.collapsed) keySink.forceActiveFocus();
            }
            onMaximizeRequested: {
                window.toggleMaximize();
                keySink.forceActiveFocus();
            }
        }

        Item {
            id: toolbar
            anchors {
                left: parent.left
                right: parent.right
                top: window.nativeDecorations ? parent.top : titleStrip.bottom
            }
            height: KM.Metrics.barHeight
            visible: !window.collapsed

            readonly property int searchWidth: Math.min(
                220, Math.max(140, toolbar.width * 0.3)
            )

            Row {
                anchors {
                    fill: parent
                    leftMargin: KM.Metrics.spaceSm
                    rightMargin: KM.Metrics.spaceSm
                    topMargin: KM.Metrics.spaceXs
                    bottomMargin: KM.Metrics.spaceXs
                }
                spacing: KM.Metrics.spaceXs

                Rectangle {
                    width: 32
                    height: 32
                    radius: 6
                    color: upMouse.containsMouse
                        ? KM.Palette.controlHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "↑"
                        color: KM.Palette.foreground
                        font.pixelSize: 16
                    }

                    MouseArea {
                        id: upMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.openPath(content.parentPath(content.currentPath))
                    }
                }

                Rectangle {
                    width: 32
                    height: 32
                    radius: 6
                    color: homeMouse.containsMouse
                        ? KM.Palette.controlHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "⌂"
                        color: KM.Palette.foreground
                        font.pixelSize: 16
                    }

                    MouseArea {
                        id: homeMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.openPath(content.homePath)
                    }
                }

                Rectangle {
                    width: 32
                    height: 32
                    radius: 6
                    color: refreshMouse.containsMouse
                        ? KM.Palette.controlHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: "↻"
                        color: KM.Palette.foreground
                        font.pixelSize: 16
                    }

                    MouseArea {
                        id: refreshMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.refresh()
                    }
                }

                Rectangle {
                    id: addressField
                    width: Math.max(
                        120, toolbar.width - 132 - toolbar.searchWidth
                    )
                    height: 32
                    radius: KM.Metrics.radius
                    color: KM.Palette.glass ? "#14ffffff" : KM.Palette.controlHover
                    border {
                        width: 1
                        color: KM.Palette.border
                    }

                    TextInput {
                        id: pathInput
                        anchors {
                            fill: parent
                            leftMargin: KM.Metrics.spaceSm
                            rightMargin: KM.Metrics.spaceSm
                        }
                        verticalAlignment: TextInput.AlignVCenter
                        text: content.currentPath
                        color: KM.Palette.foreground
                        font.pixelSize: 12
                        onActiveFocusChanged: {
                            if (activeFocus) selectAll();
                        }
                        onAccepted: {
                            content.openPath(this.text);
                            keySink.forceActiveFocus();
                        }
                    }
                }

                Rectangle {
                    id: searchField
                    width: toolbar.searchWidth
                    height: 32
                    radius: KM.Metrics.radius
                    color: KM.Palette.glass ? "#14ffffff" : KM.Palette.controlHover
                    border {
                        width: 1
                        color: KM.Palette.border
                    }

                    Text {
                        anchors {
                            left: parent.left
                            leftMargin: KM.Metrics.spaceSm
                            verticalCenter: parent.verticalCenter
                        }
                        text: "⌕"
                        color: KM.Palette.foreground
                        opacity: 0.6
                        font.pixelSize: 13
                    }

                    TextInput {
                        id: searchInput
                        anchors {
                            fill: parent
                            leftMargin: KM.Metrics.spaceMd + 2
                            rightMargin: KM.Metrics.spaceSm
                        }
                        verticalAlignment: TextInput.AlignVCenter
                        color: KM.Palette.foreground
                        font.pixelSize: 12
                        onActiveFocusChanged: {
                            if (activeFocus) selectAll();
                        }
                        onTextChanged: content.setSearch(this.text)
                        Keys.onPressed: event => {
                            if (event.key !== Qt.Key_Escape) return false;
                            content.clearSearch();
                            keySink.forceActiveFocus();
                            event.accepted = true;
                            return true;
                        }
                    }

                    Text {
                        anchors {
                            left: parent.left
                            leftMargin: KM.Metrics.spaceMd + 2
                            verticalCenter: parent.verticalCenter
                        }
                        visible: searchInput.text.length === 0
                        text: "Search"
                        color: KM.Palette.foreground
                        opacity: 0.45
                        font.pixelSize: 12
                    }
                }
            }
        }

        Item {
            id: body
            anchors {
                fill: parent
                topMargin: window.nativeDecorations
                    ? KM.Metrics.barHeight + KM.Metrics.spaceXs
                    : KM.Metrics.barHeight * 2
                bottomMargin: KM.Metrics.spaceMd
                leftMargin: KM.Metrics.spaceMd
                rightMargin: KM.Metrics.spaceMd
            }
            visible: !window.collapsed

            Item {
                id: sidebar
                anchors {
                    top: parent.top
                    bottom: parent.bottom
                    left: parent.left
                }
                // The sidebar owns the full height of the restored body. Keep
                // a comfortable minimum, but let it grow with wide windows so
                // both pills always occupy the whole left column while KWin
                // resizes the surface.
                width: Math.max(168, Math.min(240, parent.width * 0.24))

                KM.FilesPinnedSection {
                    id: pinnedSection
                    heading: "Pinned"
                    items: content.pinnedPaths
                    explorer: content
                    anchors {
                        top: parent.top
                        left: parent.left
                        right: parent.right
                    }
                    height: (parent.height - KM.Metrics.spaceSm) / 2
                }

                KM.FilesSidebarSection {
                    id: drivesSection
                    heading: "Drives"
                    items: content.drives
                    explorer: content
                    anchors {
                        top: pinnedSection.bottom
                        topMargin: KM.Metrics.spaceSm
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                    }
                }
            }

            // The right pane is its own glass pill inside the window's shared
            // backdrop blur, with the same gap as Pinned and Drives.
            Rectangle {
                id: listingPanel
                anchors {
                    top: parent.top
                    bottom: parent.bottom
                    left: sidebar.right
                    right: parent.right
                    leftMargin: KM.Metrics.spaceSm
                }
                radius: KM.Metrics.radius
                color: KM.Palette.glass ? KM.Palette.pillTint : KM.Palette.surface
                border {
                    width: 1
                    color: KM.Palette.pillBorder
                }
                clip: true

                // The pointer catcher below drives the row highlight so the
                // faint backplate appears while merely hovering too.
                property int hoveredIndex: -1

                // ListView recycles its delegates, so resizing does not relayout
                // every entry in a large directory.
                ListView {
                    id: listingFlick
                    anchors {
                        fill: parent
                        margins: KM.Metrics.spaceSm
                    }
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: content.visibleEntries
                    currentIndex: content.selectedIndex

                    delegate: Item {
                        width: listingFlick.width
                        height: 34

                        KM.KrystalHoverBackplate {
                            anchors.fill: parent
                            radius: 6
                            hovered: index === listingPanel.hoveredIndex
                            active: index === content.selectedIndex
                        }

                        KM.FileIcon {
                            anchors {
                                left: parent.left
                                leftMargin: KM.Metrics.spaceSm
                                verticalCenter: parent.verticalCenter
                            }
                            name: modelData.name
                            isDir: modelData.isDir
                            fallback: modelData.isDir ? "▸" : "•"
                        }

                        Text {
                            anchors {
                                left: parent.left
                                leftMargin: KM.Metrics.spaceMd + 12
                                verticalCenter: parent.verticalCenter
                            }
                            width: Math.max(100, parent.width - 190)
                            text: content.searchActive
                                ? modelData.path : modelData.name
                            elide: Text.ElideMiddle
                            color: KM.Palette.foreground
                            font.pixelSize: 13
                        }

                        Text {
                            anchors {
                                right: parent.right
                                rightMargin: KM.Metrics.spaceSm
                                verticalCenter: parent.verticalCenter
                            }
                            width: 80
                            horizontalAlignment: Text.AlignRight
                            text: modelData.isDir
                                ? "" : content.formatSize(modelData.size)
                            color: KM.Palette.foreground
                            opacity: 0.65
                            font.pixelSize: 11
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton
                            onClicked: {
                                content.selectedIndex = index;
                                keySink.forceActiveFocus();
                            }
                            onDoubleClicked: content.activate(index)
                        }
                    }
                }

                MouseArea {
                    id: listingPointer
                    anchors.fill: listingFlick
                    acceptedButtons: Qt.RightButton
                    hoverEnabled: true
                    z: 2

                    function updateHovered(px, py) {
                        listingPanel.hoveredIndex = listingFlick.indexAt(
                            px, py + listingFlick.contentY
                        );
                    }

                    onPositionChanged: function(mouse) {
                        updateHovered(mouse.x, mouse.y);
                    }
                    onEntered: updateHovered(listingPointer.mouseX,
                                             listingPointer.mouseY)
                    onExited: listingPanel.hoveredIndex = -1
                    onCanceled: listingPanel.hoveredIndex = -1

                    onClicked: function(mouse) {
                        const pos = mapToItem(surface, mouse.x, mouse.y);
                        const row = listingFlick.indexAt(
                            mouse.x, mouse.y + listingFlick.contentY
                        );
                        if (row >= 0) {
                            content.selectedIndex = row;
                            const entry = content.visibleEntries[row];
                            if (entry && !entry.isDir
                                && content.isArchive(entry.name || entry.path)) {
                                content.extract(entry.path);
                                keySink.forceActiveFocus();
                                return;
                            }
                        }
                        contextMenu.showAt(pos.x, pos.y, row);
                    }
                }

                // Keep the hovered row correct when the list scrolls under a
                // stationary pointer.
                Connections {
                    target: listingFlick
                    function onContentYChanged() {
                        if (listingPointer.containsMouse) {
                            listingPointer.updateHovered(
                                listingPointer.mouseX, listingPointer.mouseY
                            );
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: content.visibleEntries.length === 0
                    text: content.searchActive
                        ? (content.searching ? "Searching…" : "No matches")
                        : "Empty folder"
                    color: KM.Palette.foreground
                    opacity: 0.6
                    font.pixelSize: 13
                }
            }

            Text {
                anchors {
                    left: parent.left
                    leftMargin: KM.Metrics.spaceSm
                    bottom: parent.bottom
                }
                visible: !!content.errorText
                text: content.errorText
                color: KM.Palette.dangerHover
                font.pixelSize: 11
            }

            Text {
                anchors {
                    right: parent.right
                    rightMargin: KM.Metrics.spaceSm
                    bottom: parent.bottom
                }
                visible: !!content.noticeText && !content.errorText
                text: content.noticeText
                color: KM.Palette.foreground
                opacity: 0.7
                font.pixelSize: 11
            }
        }

        // The menu layer sits above the file list and dismisses on any click
        // outside the menu. Coordinates stay surface-local, never global.
        Item {
            id: contextLayer
            anchors.fill: parent
            visible: contextMenu.open
            z: 50

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: contextMenu.close()
            }

            KM.FilesContextMenu {
                id: contextMenu
                explorer: content
                anchorItem: surface
                maxX: surface.width
                maxY: surface.height
            }

            Connections {
                target: contextMenu
                function onOpenChanged() {
                    if (!contextMenu.open) keySink.forceActiveFocus();
                }
            }
        }

        // Keyboard navigation lives on an invisible item so mouse clicks on
        // rows still work without stealing the compositor drag area.
        Item {
            id: keySink
            anchors.fill: body
            visible: !window.collapsed
            focus: true
            Keys.enabled: true
            Keys.onPressed: event => {
                const control = event.modifiers & Qt.ControlModifier;
                const alt = event.modifiers & Qt.AltModifier;

                if (event.key === Qt.Key_Escape && contextMenu.open) {
                    contextMenu.close();
                    event.accepted = true;
                    return true;
                }
                if (control && event.key === Qt.Key_F) {
                    searchInput.selectAll();
                    searchInput.forceActiveFocus();
                    event.accepted = true;
                    return true;
                }
                if (control && event.key === Qt.Key_L) {
                    pathInput.selectAll();
                    pathInput.forceActiveFocus();
                    event.accepted = true;
                    return true;
                }
                if (control && event.key === Qt.Key_R) {
                    content.refresh();
                    event.accepted = true;
                    return true;
                }
                if (control && event.key === Qt.Key_H) {
                    content.openPath(content.homePath);
                    event.accepted = true;
                    return true;
                }
                if (control && event.key === Qt.Key_C
                    && content.selectedIndex >= 0) {
                    const entry = content.visibleEntries[content.selectedIndex];
                    if (entry) content.copyItem(entry.path);
                    event.accepted = true;
                    return true;
                }
                if (alt && event.key === Qt.Key_Up) {
                    content.openPath(content.parentPath(content.currentPath));
                    event.accepted = true;
                    return true;
                }
                if (pathInput.activeFocus || searchInput.activeFocus) return false;
                if (control && event.key === Qt.Key_V) {
                    content.paste();
                    event.accepted = true;
                    return true;
                }
                if (event.key === Qt.Key_Up) {
                    content.moveSelection(-1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Down) {
                    content.moveSelection(1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return
                    || event.key === Qt.Key_Enter) {
                    content.activate(content.selectedIndex);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Backspace) {
                    content.openPath(content.parentPath(content.currentPath));
                    event.accepted = true;
                } else if (event.key === Qt.Key_Delete
                    && content.selectedIndex >= 0) {
                    const entry = content.visibleEntries[content.selectedIndex];
                    if (entry) content.remove(entry.path);
                    event.accepted = true;
                } else if (event.key === Qt.Key_F5) {
                    content.refresh();
                    event.accepted = true;
                }
                return false;
            }
        }

        Text {
            anchors {
                left: parent.left
                leftMargin: KM.Metrics.spaceMd
                verticalCenter: titleStrip.verticalCenter
            }
            visible: window.collapsed && !window.nativeDecorations
            text: "Krystal Files — " + content.currentPath
            color: KM.Palette.foreground
            opacity: 0.8
            font.pixelSize: 13
        }
    }
}
