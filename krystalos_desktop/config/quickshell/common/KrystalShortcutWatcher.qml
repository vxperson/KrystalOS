// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode routes global shortcuts through KWin's bridge log: KWin scripts
// and the native Meta-tap spy write OFKEY lines there. WindowModel is only
// instantiated when Quickshell draws its own titlebars, so keep the shortcut
// tail independent of it. Light Mode uses sway bindsyms and needs no watcher.
import Quickshell
import Quickshell.Io
import qs.common as KM

Scope {
    id: root

    function handleLine(line) {
        const marker = line.indexOf("OFKEY ");
        if (marker < 0) return;
        try {
            const key = JSON.parse(line.slice(marker + 6));
            if (key && key.name) {
                console.log(`[KrystalOS] shortcut ${key.name}`);
                if (key.name === "search"
                        && KM.KrystalDockState.menu !== "search")
                    KM.KrystalDockState.searchShortcutToken++;
                KM.KrystalDockState.toggle(key.name);
            }
        } catch (e) {}
    }

    Process {
        id: kwinShortcutTail
        running: KM.Environment.glass
        command: [
            "bash", "-c",
            "log=\"${KRYSTALOS_KWIN_LOG:-$XDG_RUNTIME_DIR/krystalos/kwin.log}\"; " +
            "for i in $(seq 1 30); do [ -f \"$log\" ] && break; sleep 0.1; done; " +
            "[ -f \"$log\" ] || exit 0; " +
            // Only new key lines matter. Replaying the tail on shell reload
            // would toggle every shortcut that happened before the restart.
            "exec tail -n 0 -F \"$log\""
        ]
        stdout: SplitParser {
            onRead: data => root.handleLine(data)
        }
    }
}
