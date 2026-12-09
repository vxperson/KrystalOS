// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode foreign titlebar: same geometry and controls as the flat
// version, plus real backdrop blur behind the bar.
import Quickshell
import Quickshell.Wayland
import qs.common as KM

ForeignTitleBar {
    id: root

    BackgroundEffect.blurRegion: KM.Palette.glass ? blurRegion : null

    Region {
        id: blurRegion
        item: root.barItem
        // Match the bar's rounded top; its bottom edge stays square where it
        // overlaps the window below.
        topLeftRadius: root.barItem.corner
        topRightRadius: root.barItem.corner
    }
}
