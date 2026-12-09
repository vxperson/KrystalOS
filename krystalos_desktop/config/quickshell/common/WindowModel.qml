// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Compositor-neutral list of foreign windows. Normal Mode tails a small KWin
// bridge log; Light Mode polls sway's tree. The UI only sees stable roles, so
// a future compositor adapter can be added without touching the titlebars.
pragma Singleton

import Quickshell
import Quickshell.Io
import QtQuick
import QtQml.Models
import qs.common as KM

Singleton {
    id: root

    readonly property bool bridgeEnabled:
        Quickshell.env("KRYSTALOS_DISABLE_WINDOW_BRIDGE") !== "1"
    readonly property alias windows: windowModel

    property int lastCount: -1
    // Bumped after every snapshot so views that group windows (the dock's
    // running-app strip) can rebuild even when only a row property changed.
    property int revision: 0
    property string lastFingerprint: ""
    property string lastNativeFingerprint: ""
    // Native Quickshell toplevels are deliberately absent from the foreign
    // window list. The KWin bridge exposes them separately so Start shortcuts
    // and the dock can activate an existing KrystalOS window by its title.
    property var nativeWindows: []

    // KWin reports the pointer from the compositor, not from Quickshell's
    // moving overlay. Drag code can use it without a feedback loop.
    property int cursorX: 0
    property int cursorY: 0
    property int pendingCursorX: 0
    property int pendingCursorY: 0
    readonly property int cursorFrameMs: 16

    ListModel { id: windowModel }

    Component.onCompleted: {
        console.log(`[KrystalOS] window model ready (bridge=${root.bridgeEnabled})`);
    }

    function sync(list) {
        const seen = {};
        for (let i = 0; i < list.length; i++) seen[list[i].winId] = true;

        for (let i = windowModel.count - 1; i >= 0; i--) {
            if (!seen[windowModel.get(i).winId]) windowModel.remove(i);
        }

        for (let i = 0; i < list.length; i++) {
            const data = list[i];
            let row = -1;
            for (let j = 0; j < windowModel.count; j++) {
                if (windowModel.get(j).winId === data.winId) {
                    row = j;
                    break;
                }
            }

            if (row === -1) {
                windowModel.append(data);
                continue;
            }

            const current = windowModel.get(row);
            for (const key in data) {
                if (current[key] !== data[key]) {
                    windowModel.setProperty(row, key, data[key]);
                }
            }
        }

        if (windowModel.count !== lastCount) {
            lastCount = windowModel.count;
            console.log(`[KrystalOS] foreign windows: ${lastCount}`);
        }

        // Light Mode polls sway every 350 ms. Rebuilding the dock's running
        // group on an unchanged snapshot would recreate its delegates under
        // the pointer, so only bump revision when something visible changed.
        let signature = "";
        for (let i = 0; i < windowModel.count; i++) {
            const row = windowModel.get(i);
            signature += row.winId + ":" + row.winAppId + ":" + row.winPid
                + ":" + row.winTitle + ":" + row.winActive + ":"
                + row.winMinimized + ";";
        }
        if (signature !== root.lastFingerprint) {
            root.lastFingerprint = signature;
            root.revision++;
        }
    }

    function queueCursor(x, y) {
        root.pendingCursorX = x;
        root.pendingCursorY = y;
        if (!cursorTimer.running) cursorTimer.start();
    }

    function handleKwinLine(line) {
        const cursorMarker = line.indexOf("OFCUR ");
        if (cursorMarker >= 0) {
            try {
                const cursor = JSON.parse(line.slice(cursorMarker + 6));
                root.queueCursor(
                    Math.round(cursor.x), Math.round(cursor.y)
                );
            } catch (e) {}
            return;
        }

        const keyMarker = line.indexOf("OFKEY ");
        if (keyMarker >= 0) {
            // Shortcuts are handled by KrystalShortcutWatcher, which runs even
            // when Quickshell does not draw titlebars. Ignore them here so a
            // single key press never toggles twice.
            return;
        }

        const nativeMarker = line.indexOf("OFNATIVE ");
        if (nativeMarker >= 0) {
            try {
                const parsed = JSON.parse(line.slice(nativeMarker + 9));
                const next = Array.isArray(parsed) ? parsed : [];
                let signature = "";
                for (let i = 0; i < next.length; i++) {
                    const w = next[i];
                    signature += w.id + ":" + w.caption + ":" + w.pid + ":"
                        + w.minimized + ":" + w.active + ";";
                }
                // Activation and window changes arrive often. Only publish a
                // new native list when something the dock uses changed, so its
                // delegates are not recreated under the pointer.
                if (signature !== root.lastNativeFingerprint) {
                    root.lastNativeFingerprint = signature;
                    root.nativeWindows = next;
                    root.revision++;
                }
            } catch (e) {}
            return;
        }

        const marker = line.indexOf("OFWIN ");
        if (marker < 0) return;

        let list;
        try {
            list = JSON.parse(line.slice(marker + 6));
        } catch (e) {
            return;
        }
        if (!Array.isArray(list)) return;

        const out = [];
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            // Quickshell layer surfaces and its native toplevels are shell
            // windows, not foreign applications. The bridge already hides
            // them, but window-action snapshots must not reintroduce them.
            if (!w || w.resClass === "quickshell"
                    || w.resClass === "org.quickshell") continue;
            if (!w.resClass && !w.caption) continue;
            if (w.normalWindow === false) continue;
            if (w.onCurrentDesktop === false) continue;
            if (!(w.width > 0) || !(w.height > 0)) continue;

            out.push({
                winId: String(w.id),
                winTitle: w.caption || "",
                winAppId: w.resClass || "",
                winPid: w.pid || 0,
                winX: Math.round(w.x),
                winY: Math.round(w.y),
                winWidth: Math.round(w.width),
                winHeight: Math.round(w.height),
                winMaximized: w.maximizeMode === 3 || w.maximized === true,
                winMinimized: w.minimized === true,
                winFullscreen: w.fullscreen === true,
                winActive: w.active === true,
                winKind: "kwin"
            });
        }

        sync(out);
    }

    function parseSwayTree(text) {
        let tree;
        try {
            tree = JSON.parse(text);
        } catch (e) {
            return;
        }

        const out = [];
        function walk(node) {
            if (!node) return;

            const appId = node.app_id || "";
            const hasWindow = appId.length > 0
                || (node.window !== null && node.window !== undefined);

            if (hasWindow
                    && node.visible !== false
                    && node.rect
                    && node.rect.width > 0
                    && node.rect.height > 0
                    && appId !== "quickshell") {
                out.push({
                    winId: String(node.id),
                    winTitle: node.name || "",
                    winAppId: appId,
                    winPid: node.pid || 0,
                    winX: Math.round(node.rect.x),
                    winY: Math.round(node.rect.y),
                    winWidth: Math.round(node.rect.width),
                    winHeight: Math.round(node.rect.height),
                    // sway uses fullscreen for both "maximize" and real
                    // fullscreen, so keep the titlebar available to restore.
                    winMaximized: (node.fullscreen_mode || 0) !== 0,
                    winMinimized: false,
                    winFullscreen: false,
                    winActive: node.focused === true,
                    winKind: "sway"
                });
            }

            const groups = ["nodes", "floating_nodes"];
            for (let i = 0; i < groups.length; i++) {
                const children = node[groups[i]];
                if (Array.isArray(children)) {
                    for (let j = 0; j < children.length; j++) walk(children[j]);
                }
            }
        }

        walk(tree);
        sync(out);
    }

    function runAction(action, id, x, y) {
        if (!root.bridgeEnabled) return;
        if (actionProcess.running) return;

        const command = ["krystalos-window-action", action];
        // A running dock entry can span several windows. Pass them as one
        // comma-separated target so the helper can act on the whole group in
        // a single KWin script instead of racing the process guard.
        const target = Array.isArray(id) ? id.map(String).join(",") : id;
        if (target !== undefined && target !== null && String(target).length > 0) {
            command.push(String(target));
        }
        if (x !== undefined && y !== undefined) {
            command.push(String(x), String(y));
        }
        actionProcess.exec(command);
    }

    function closeWindow(id) { runAction("close", id); }
    function minimizeWindow(id) { runAction("minimize", id); }
    function restoreWindow(id) { runAction("restore", id); }
    function toggleMaximize(id) { runAction("maximize", id); }
    function activate(id) { runAction("activate", id); }
    function closeWindows(ids) { runAction("close", ids); }
    function minimizeWindows(ids) { runAction("minimize", ids); }
    function activateWindows(ids) { runAction("activate", ids); }

    // Raise one of our own KWin-managed toplevels. Quickshell's requestActivate
    // only requests keyboard focus; asking KWin to activate the window also
    // lifts it above the launcher and other apps.
    function activateNative(title) {
        const rows = root.nativeWindows || [];
        for (let i = 0; i < rows.length; i++) {
            if (rows[i].caption === title && rows[i].id) {
                runAction("activate", rows[i].id);
                return true;
            }
        }
        return false;
    }

    function moveWindowTo(id, x, y) {
        if (actionProcess.running) return;
        runAction("move-to", id, Math.round(x), Math.round(y));
    }

    Timer {
        id: cursorTimer
        interval: root.cursorFrameMs
        repeat: false
        onTriggered: {
            root.cursorX = root.pendingCursorX;
            root.cursorY = root.pendingCursorY;
        }
    }

    Process {
        id: kwinTail
        running: root.bridgeEnabled && KM.Environment.glass
        command: [
            "bash", "-c",
            "log=\"${KRYSTALOS_KWIN_LOG:-$XDG_RUNTIME_DIR/krystalos/kwin.log}\"; " +
            "for i in $(seq 1 30); do [ -f \"$log\" ] && break; sleep 0.1; done; " +
            "[ -f \"$log\" ] || exit 0; exec tail -n 50 -F \"$log\""
        ]
        stdout: SplitParser {
            onRead: data => root.handleKwinLine(data)
        }
        stderr: SplitParser {
            onRead: data => {}
        }
    }

    Process {
        id: swayTree
        command: [
            "bash", "-c",
            "sock=$(ls -t \"$XDG_RUNTIME_DIR\"/sway-ipc.*.sock 2>/dev/null | head -n1); " +
            "[ -n \"$sock\" ] || exit 0; SWAYSOCK=\"$sock\" exec swaymsg -t get_tree"
        ]
        stdout: StdioCollector {
            waitForEnd: true
            onStreamFinished: {
                if (text.length > 0) root.parseSwayTree(text);
            }
        }
        stderr: SplitParser {
            onRead: data => {}
        }
    }

    Timer {
        interval: 350
        repeat: true
        running: root.bridgeEnabled && !KM.Environment.glass
        onTriggered: {
            if (!swayTree.running) swayTree.running = true;
        }
    }

    Process {
        id: actionProcess
        stderr: SplitParser {
            onRead: data => {}
        }
    }

    // A shell reload loses any snapshot that was printed before the tail
    // process attached. Ask the bridge for one current snapshot shortly after
    // startup. In Light Mode the poller already does this, so the action is a
    // no-op.
    Timer {
        interval: 1200
        repeat: false
        running: root.bridgeEnabled
        onTriggered: root.runAction("refresh")
    }
}
