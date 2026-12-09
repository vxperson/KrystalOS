// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Light Mode Krystal Terminal. The terminal itself lives in the shared content
// component; this shell only supplies the layer-shell window geometry used by
// sway, where there are no native KWin decorations.
import Quickshell
import QtQml
import QtQuick
import qs.common as KM

KM.MovableWindow {
    id: root

    // Variants assigns modelData after creating the delegate, so this must
    // not be a required property.
    property var modelData
    screen: modelData
    appId: "terminal"
    startsClosed: true

    readonly property alias terminalItem: content.terminalItem

    freeX: KM.Metrics.spaceLg * 15
    freeY: KM.Metrics.spaceLg * 5
    freeWidth: 760
    freeHeight: 460
    collapsedHeight: KM.Metrics.barHeight
    minimumWidth: 420
    minimumHeight: 220

    KM.KrystalTerminalContent {
        id: content
        anchors.fill: parent
        window: root
    }
}
