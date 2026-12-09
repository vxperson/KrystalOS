// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode Dashboard: same grid, plus backdrop blur behind the panel.
import Quickshell
import Quickshell.Wayland
import qs.common as KM

KrystalDashboardWindow {
    id: root

    BackgroundEffect.blurRegion: KM.Palette.glass ? blurRegion : null

    Region {
        id: blurRegion
        item: root.panelItem
        radius: root.panelItem.radius
    }
}
