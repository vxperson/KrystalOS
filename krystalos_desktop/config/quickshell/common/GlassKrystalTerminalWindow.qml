// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode Krystal Terminal: a real KWin-managed toplevel with native
// decorations and KWin-driven move/resize/animation. The whole terminal
// surface participates in KWin's backdrop blur.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.common as KM

KM.DecoratedWindow {
    id: root

    property var modelData
    screen: modelData
    appId: "terminal"
    startsClosed: true

    title: "Krystal Terminal"
    minimumSize: Qt.size(420, 220)
    implicitWidth: 760
    implicitHeight: 460

    readonly property alias terminalItem: content.terminalItem

    BackgroundEffect.blurRegion: KM.Palette.glass ? blurRegion : null

    Region {
        id: blurRegion
        item: root.terminalItem
        radius: root.terminalItem.radius
    }

    KM.KrystalTerminalContent {
        id: content
        anchors.fill: parent
        window: root
    }
}
