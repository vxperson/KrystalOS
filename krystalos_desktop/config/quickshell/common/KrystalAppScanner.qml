// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Runs krystalos-app-scan and publishes the result to KrystalAppModel. This must be
// a normal Scope rather than a singleton: Quickshell does not start Process
// children that live inside a pragma Singleton.
import QtQml
import Quickshell
import Quickshell.Io
import qs.common as KM

Scope {
    id: root

    property string scanCommand: ""

    function quote(value) {
        return "'" + String(value || "").replace(/'/g, "'\\''") + "'";
    }

    function restart() {
        scanner.running = false;
        scanner.running = true;
    }

    Component.onCompleted: {
        const override = Quickshell.env("KRYSTALOS_APP_SCAN") || "";
        const installed = "/usr/local/bin/krystalos-app-scan";
        const dev = Quickshell.shellPath("../../../bin/krystalos-app-scan");
        root.scanCommand = [
            "scan=", root.quote(override || installed), "; ",
            "[ -x \"$scan\" ] || scan=", root.quote(dev), "; ",
            "exec bash \"$scan\""
        ].join("");
        KM.KrystalAppModel.begin();
        root.restart();
    }

    Process {
        id: scanner
        command: ["bash", "-c", root.scanCommand]
        running: false

        stdout: SplitParser {
            onRead: line => KM.KrystalAppModel.addLine(line)
        }

        onExited: {
            KM.KrystalAppModel.finish();
            console.log(`[KrystalOS] found ${KM.KrystalAppModel.apps.length} installed applications`);
        }
    }

    // Pick up applications installed while the shell is running.
    Timer {
        interval: 60000
        repeat: true
        running: true
        onTriggered: root.restart()
    }
}
