// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Shared spacing / sizing values. UI elements should use these instead of
// magic numbers so both modes stay visually consistent.
pragma Singleton

import Quickshell

Singleton {
    readonly property real unit: 4

    readonly property real spaceXs: unit
    readonly property real spaceSm: unit * 2
    readonly property real spaceMd: unit * 4
    readonly property real spaceLg: unit * 6

    readonly property real radius: KrystalAnimations.windowRadius
    readonly property real barHeight: 40
    readonly property int animationMs:
        KrystalAnimations.enabled ? KrystalAnimations.duration : 0
}
