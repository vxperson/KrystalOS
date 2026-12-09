// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Light Mode Krystal Calculator. The calculator lives in the shared content
// component; this shell only supplies the flat layer-shell window geometry
// used by sway, where there are no native decorations or backdrop blur.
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
    appId: "calculator"
    startsClosed: true

    title: "Krystal Calculator"
    readonly property alias calculatorItem: content.calculatorItem

    freeX: KM.Metrics.spaceLg * 19
    freeY: KM.Metrics.spaceLg
    freeWidth: 360
    freeHeight: 460
    collapsedHeight: KM.Metrics.barHeight
    minimumWidth: 300
    minimumHeight: 340

    KM.KrystalCalculatorContent {
        id: content
        anchors.fill: parent
        window: root
    }
}
