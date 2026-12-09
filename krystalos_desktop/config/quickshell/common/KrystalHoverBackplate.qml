// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// One faint rounded backplate for pointer feedback. Sidebar rows, file rows,
// Start tiles and Search results all use it so hovering looks the same
// everywhere: barely visible at rest, a touch stronger while hovered/active.
import QtQuick
import qs.common as KM

Rectangle {
    id: backplate

    property bool hovered: false
    property bool active: false

    radius: 6
    color: KM.Palette.controlHover
    opacity: backplate.active ? 0.9 : (backplate.hovered ? 0.45 : 0)
    border.width: 0
}
