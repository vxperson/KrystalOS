// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode Krystal Files: a KWin-managed toplevel with native decorations and
// KWin-driven move/resize/animation. The whole browsing surface keeps its
// backdrop blur; the file list is a separate glass pill inside that surface.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.common as KM

KM.DecoratedWindow {
    id: root

    property var modelData
    screen: modelData
    appId: "files"
    startsClosed: true

    title: "Krystal Files"
    minimumSize: Qt.size(560, 260)
    implicitWidth: 720
    implicitHeight: 460

    readonly property alias surfaceItem: content.surfaceItem

    BackgroundEffect.blurRegion: KM.Palette.glass ? blurRegion : null

    Region {
        id: blurRegion
        item: root.surfaceItem
        radius: root.surfaceItem.radius
    }

    KM.KrystalFilesContent {
        id: content
        anchors.fill: parent
        window: root
    }
}
