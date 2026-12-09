// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode Start/Search launcher: one surface, with backdrop blur behind
// the whole morphing panel.
import Quickshell
import Quickshell.Wayland
import qs.common as KM

KrystalLauncherWindow {
    id: root

    BackgroundEffect.blurRegion: KM.Palette.glass ? blurRegion : null

    Region {
        id: blurRegion
        item: root.panelItem
        radius: root.panelItem.radius
    }
}
