// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// File-backed storage for KrystalDockPins. This is a Scope, not a singleton:
// Quickshell does not start FileView children that live inside a pragma Singleton.
import QtQml
import Quickshell
import Quickshell.Io
import qs.common as KM

Scope {
    id: root

    readonly property string filePath: KM.KrystalDockPins.filePath
    property bool pendingWrite: false

    function writePins() {
        if (!root.filePath) return;
        // A click can arrive before the initial FileView load completes. Hold
        // that write until the load finishes so it cannot overwrite the pin.
        if (!pinsFile.loaded) {
            root.pendingWrite = true;
            return;
        }
        pinsFile.setText(KM.KrystalDockPins.serialize());
    }

    function loadPins() {
        KM.KrystalDockPins.begin();
        const text = pinsFile.loaded ? pinsFile.text() : "";
        const lines = String(text).split(/\r?\n/);
        for (const line of lines) {
            if (line.trim())
                KM.KrystalDockPins.addLine(line);
        }
        KM.KrystalDockPins.finish();
    }

    FileView {
        id: pinsFile
        path: root.filePath
        atomicWrites: true

        onLoaded: {
            root.loadPins();
            if (root.pendingWrite) {
                root.pendingWrite = false;
                pinsFile.setText(KM.KrystalDockPins.serialize());
            }
        }
        onLoadFailed: {
            root.loadPins();
            if (root.pendingWrite) {
                root.pendingWrite = false;
                pinsFile.setText(KM.KrystalDockPins.serialize());
            }
        }
        onSaveFailed: console.log("[KrystalOS] could not save dock pins")
    }

    Connections {
        target: KM.KrystalDockPins
        function onStoreRequested() { root.writePins(); }
    }
}
