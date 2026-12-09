// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Small bridge between the Settings app and the file-backed store. Views edit
// the live singletons directly and call save() once a change is committed.
pragma Singleton

import Quickshell

Singleton {
    signal saveRequested()
    signal resetRequested()

    readonly property string appName: "Krystal Settings"
    readonly property string version: "0.1"

    function save() { root.saveRequested(); }
    function reset() { root.resetRequested(); }
}
