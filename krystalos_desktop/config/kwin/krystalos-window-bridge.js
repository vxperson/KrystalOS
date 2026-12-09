// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// KWin side of the KrystalOS window bridge. Quickshell has no generic D-Bus
// service module, so the bridge prints compact JSON snapshots to stderr.
// krystalos-session redirects KWin stderr to $XDG_RUNTIME_DIR/krystalos/kwin.log
// and WindowModel.qml tails that file.

var ofWatched = {};
var ofDecorated = {};
var ofTilingCleared = {};

// Quickshell uses two resource classes: layer-shell surfaces report
// "quickshell", while its native FloatingWindow toplevels report
// "org.quickshell". Both are KrystalOS-owned, so neither should be treated as a
// foreign window by the overlay-titlebar fallback.
function ofIsQuickshell(w) {
    if (!w) return false;
    var cls = w.resourceClass;
    return cls === "quickshell" || cls === "org.quickshell";
}

// KWin 6 creates a default three-column tiling layout when a monitor has no
// saved layout. That layout snaps windows to grid zones as they are dragged,
// which makes our overlay titlebar appear to move at a different pace. Remove
// every tile so windows stay fully free-moving.
function ofDisableTiling() {
    var screens = workspace.screens || [];
    var desktops = workspace.desktops || [];
    for (var s = 0; s < screens.length; s++) {
        for (var d = 0; d < desktops.length; d++) {
            var key = String(s) + ":" + String(d);
            if (ofTilingCleared[key]) continue;
            var root;
            try {
                root = workspace.rootTile(screens[s], desktops[d]);
            } catch (e) {
                continue;
            }
            if (!root || !root.tiles) continue;
            var removed = 0;
            while (root.tiles.length > 0 && removed < 20) {
                var tile = root.tiles[0];
                if (!tile || !tile.canBeRemoved) break;
                tile.remove();
                removed++;
            }
            ofTilingCleared[key] = true;
        }
    }
}
ofDisableTiling();

function ofCursor() {
    try {
        var c = workspace.cursorPos;
        return { x: Math.round(c.x), y: Math.round(c.y) };
    } catch (e) {
        return { x: 0, y: 0 };
    }
}

function ofSendCursor() {
    // Pointer-only line: a full window snapshot on every motion event would
    // flood Quickshell and make drags lag behind the cursor.
    print("OFCUR " + JSON.stringify(ofCursor()));
}

function ofWindowData(w, reason) {
    var g = w.frameGeometry;
    return {
        reason: reason,
        cursor: ofCursor(),
        id: String(w.internalId),
        caption: w.caption,
        resClass: w.resourceClass,
        pid: w.pid || 0,
        x: g.x,
        y: g.y,
        width: g.width,
        height: g.height,
        minimized: w.minimized === true,
        active: w.active === true,
        maximizeMode: w.maximizeMode,
        fullscreen: w.fullScreen === true,
        normalWindow: w.normalWindow !== false
    };
}

function ofSend(reason) {
    var out = [];
    var nativeOut = [];
    var windows = workspace.windowList();
    for (var i = 0; i < windows.length; i++) {
        var w = windows[i];
        // KrystalOS owns these windows. Native apps already have KWin's own
        // decoration, and layer-shell surfaces are not application windows.
        if (ofIsQuickshell(w)) {
            // Native toplevels still need an id the shell can activate when a
            // Start shortcut is pressed. Keep them out of the foreign window
            // list, but expose them on a separate line.
            if (w.resourceClass === "org.quickshell" && w.caption) {
                nativeOut.push(ofWindowData(w, reason));
            }
            continue;
        }
        // KWin's internal desktop/background client has neither a class nor a
        // caption. It is not an application window and must not get a bar.
        if (!w.resourceClass && !w.caption) continue;
        out.push(ofWindowData(w, reason));
    }
    print("OFWIN " + JSON.stringify(out));
    print("OFNATIVE " + JSON.stringify(nativeOut));
}

function ofDecorate(w) {
    // Decoration is now handled by KWin's native KrystalOS QML decoration.
    // Only layer-shell surfaces must stay borderless; Quickshell's native
    // toplevels (org.quickshell) keep their KWin decoration.
    if (!w || w.resourceClass !== "quickshell") return;
    var id = String(w.internalId);
    if (ofDecorated[id]) return;
    ofDecorated[id] = true;
    try {
        w.noBorder = true;
    } catch (e) {
        // Some internal windows do not allow changing decorations.
    }
}

function ofWatch(w) {
    // Layer-shell surfaces have no useful state for the shell. Native
    // org.quickshell toplevels do: watch them so the dock learns when a
    // KrystalOS app is minimized, restored, renamed or activated.
    if (w.resourceClass === "quickshell") return;
    var id = String(w.internalId);
    if (ofWatched[id]) return;
    ofWatched[id] = true;

    var changed = function () { ofSend("changed"); };
    var signals = ["frameGeometryChanged", "captionChanged", "minimizedChanged", "activeChanged"];
    for (var i = 0; i < signals.length; i++) {
        try {
            if (typeof w[signals[i]] === "function") w[signals[i]].connect(changed);
        } catch (e) {
            // A signal may disappear on deleted windows; harmless here.
        }
    }
}

function ofRegister(w) {
    ofDecorate(w);
    ofWatch(w);
}

// Existing windows (the shell is started before KWin, so normally there are
// none yet, but a reload or a late script load can see some).
var initial = workspace.windowList();
for (var i = 0; i < initial.length; i++) ofRegister(initial[i]);
ofSend("load");
ofSendCursor();

workspace.windowAdded.connect(function (w) {
    ofRegister(w);
    ofSend("added");
});
workspace.windowRemoved.connect(function () { ofSend("removed"); });
workspace.windowActivated.connect(function () { ofSend("activated"); });
// Drag code needs the compositor's pointer position, not a position derived
// from the surface it is moving (which feeds back and makes the window twitch).
workspace.cursorPosChanged.connect(function () { ofSendCursor(); });
workspace.currentDesktopChanged.connect(function () {
    ofDisableTiling();
    ofSend("desktop");
});

// Shortcut reporting lives in the native KrystalOS KWin effect. KWin's script
// shortcut API did not deliver Meta-only or Meta+letter combinations reliably
// in a bare session, so the effect observes the key stream and writes OFKEY
// lines for Quickshell's KrystalShortcutWatcher.
