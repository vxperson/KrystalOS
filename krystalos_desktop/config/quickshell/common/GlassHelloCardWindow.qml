// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode hello card. It is a real KWin-managed toplevel, so KWin draws the
// titlebar and controls, handles dragging/resizing and runs its own window
// animations. Only the glass blur behind the client surface is ours.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.common as KM

KM.DecoratedWindow {
    id: root

    property var modelData
    screen: modelData

    title: "KrystalOS Hello"
    minimumSize: Qt.size(240, 120)
    implicitWidth: 320
    implicitHeight: 112

    readonly property alias cardItem: content.cardItem

    Component.onCompleted: {
        console.log('[KrystalOS] hello card created (KWin-managed)');
    }

    BackgroundEffect.blurRegion: KM.Palette.glass ? blurRegion : null

    Region {
        id: blurRegion
        item: root.cardItem
        topLeftRadius: 0
        topRightRadius: 0
        bottomLeftRadius: KM.Metrics.radius
        bottomRightRadius: KM.Metrics.radius
    }

    KM.HelloCardContent {
        id: content
        anchors.fill: parent
        window: root
    }
}
