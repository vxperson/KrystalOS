// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Live motion and compositor preferences. Metrics and KrystalTheme read these
// so the Animations controls change the shell immediately instead of being a
// preview.
pragma Singleton

import Quickshell

Singleton {
    property bool enabled: true
    property int duration: 180
    property bool blur: true
    property real windowRadius: 12
}
