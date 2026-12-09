// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode Krystal Calculator: a KWin-managed toplevel with native decorations
// and KWin-driven move/resize/animation. The whole surface joins the backdrop
// blur, matching Krystal Terminal, Krystal Files and Krystal Viewer.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.common as KM

KM.DecoratedWindow {
    id: root

    property var modelData
    screen: modelData
    appId: "calculator"
    startsClosed: true

    title: "Krystal Calculator"
    minimumSize: Qt.size(300, 340)
    implicitWidth: 360
    implicitHeight: 460

    readonly property alias calculatorItem: content.calculatorItem

    BackgroundEffect.blurRegion: KM.Palette.glass ? blurRegion : null

    Region {
        id: blurRegion
        item: root.calculatorItem
        radius: root.calculatorItem.radius
    }

    KM.KrystalCalculatorContent {
        id: content
        anchors.fill: parent
        window: root
    }
}
