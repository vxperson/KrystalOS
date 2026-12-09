// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Running applications shown after the pins. Native KrystalOS apps are matched
// from their window captions, and foreign windows are grouped by compositor app
// id, so Firefox with three windows still has one dock entry. A window is never
// invented here: the list comes from WindowModel, which tails the real
// compositor snapshot.
pragma Singleton

import Quickshell
import qs.common as KM

Singleton {
    id: root

    // Native KrystalOS windows report their app name as the caption. The
    // Hello card is intentionally not in KrystalNativeApps.apps, so it never
    // becomes a dock entry.
    function nativeAppFor(caption) {
        const text = String(caption || "").toLowerCase();
        if (!text)
            return null;
        const apps = KM.KrystalNativeApps.apps;
        for (let i = 0; i < apps.length; i++) {
            const name = String(apps[i].name || "").toLowerCase();
            if (name && text.startsWith(name))
                return apps[i];
        }
        return null;
    }

    function build() {
        // Read both revision and apps so this function participates in the
        // QML dependency graph when either the window list or the installed
        // desktop entries change.
        const revision = KM.WindowModel.revision;
        const installed = KM.KrystalAppModel.apps;
        const windows = KM.WindowModel.windows;
        const nativeWindows = KM.WindowModel.nativeWindows || [];

        const nativeGroups = [];
        const nativeById = {};
        for (let i = 0; i < nativeWindows.length; i++) {
            const row = nativeWindows[i];
            const app = root.nativeAppFor(row.caption);
            if (!app)
                continue;

            let group = nativeById[app.id];
            if (!group) {
                group = {
                    id: "native:" + app.id,
                    key: "native:" + app.id,
                    appId: app.id,
                    label: app.name,
                    icon: app.icon,
                    desktopId: "",
                    desktopFile: "",
                    nativeId: app.id,
                    running: true,
                    menu: "",
                    winIds: [],
                    pids: [],
                    winCount: 0,
                    active: false,
                    minimized: true
                };
                nativeById[app.id] = group;
                nativeGroups.push(group);
            }

            group.winIds.push(String(row.id));
            if (row.pid)
                group.pids.push(String(row.pid));
            group.winCount = group.winIds.length;
            group.active = group.active || row.active === true;
            group.minimized = group.minimized && row.minimized === true;
        }

        const groups = [];
        const byKey = {};

        for (let i = 0; i < windows.count; i++) {
            const row = windows.get(i);
            const match = KM.KrystalAppModel.matchWindow(row.winAppId);
            const classKey = KM.KrystalAppModel.normalizeWindowClass(row.winAppId)
                || KM.KrystalAppModel.normalizeWindowClass(row.winTitle);
            if (!classKey)
                continue;

            // Matching the desktop entry keeps windows with different WM
            // classes (for example a browser's private window) together.
            const key = match ? "app:" + String(match.id).toLowerCase()
                : "class:" + classKey;
            let group = byKey[key];
            if (!group) {
                group = {
                    id: "running:" + key,
                    key: key,
                    appId: classKey,
                    label: match ? match.name
                        : (row.winAppId || row.winTitle || "Application"),
                    icon: match ? String(match.icon || "")
                        : String(row.winAppId || ""),
                    desktopId: match ? String(match.id || "") : "",
                    desktopFile: match ? String(match.desktopFile || "") : "",
                    running: true,
                    menu: "",
                    winIds: [],
                    pids: [],
                    winCount: 0,
                    active: false,
                    minimized: true
                };
                byKey[key] = group;
                groups.push(group);
            }

            group.winIds.push(String(row.winId));
            if (row.winPid)
                group.pids.push(String(row.winPid));
            group.winCount = group.winIds.length;
            group.active = group.active || row.winActive === true;
            group.minimized = group.minimized && row.winMinimized === true;
        }

        // KrystalOS apps first, then foreign applications.
        return nativeGroups.concat(groups);
    }

    function activate(entry) {
        if (!entry || !entry.winIds || !entry.winIds.length)
            return false;
        KM.WindowModel.activateWindows(entry.winIds);
        return true;
    }

    // Taskbar behaviour: clicking the focused app minimizes its window group;
    // clicking any other running app restores and raises it.
    function toggle(entry) {
        if (!entry || !entry.winIds || !entry.winIds.length)
            return false;
        if (entry.active === true && entry.minimized !== true) {
            KM.WindowModel.minimizeWindows(entry.winIds);
        } else if (entry.nativeId) {
            // KWin's script API cannot reliably unminimize a Quickshell
            // toplevel; ask the shell-owned window to restore itself.
            KM.KrystalNativeApps.raise(entry.nativeId);
        } else {
            KM.WindowModel.activateWindows(entry.winIds);
        }
        return true;
    }

    function close(entry) {
        if (!entry || !entry.winIds || !entry.winIds.length)
            return false;
        KM.WindowModel.closeWindows(entry.winIds);
        return true;
    }

    function viewProcess(entry) {
        // Placeholder for the task manager's process tab. The real PIDs are
        // already carried by the bridge snapshot so the future view can select
        // the app without guessing from its title.
        const pids = (entry && entry.pids) ? entry.pids.join(",") : "";
        console.log("[KrystalOS] view process requested: "
            + (entry ? entry.label : "unknown") + " pids=" + pids);
    }
}
