// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Layer-shell hello card used by Light Mode. Normal Mode uses the same shared
// content inside a KWin-managed FloatingWindow instead.
import Quickshell
import QtQml
import QtQuick
import qs.common as KM

KM.MovableWindow {
    id: root

    // Variants assigns modelData after creating the delegate, so this cannot
    // be a required property — QML validates required properties too early.
    property var modelData
    screen: modelData
    // Exposed so GlassHelloCardWindow can blur only the card, not the shadow.
    readonly property alias cardItem: content.cardItem

    Component.onCompleted: {
        console.log('[KrystalOS] hello card created');
    }

    // Keep it out of the compositor's reserved screen space for now.
    exclusionMode: ExclusionMode.Ignore

    surfaceFormat.opaque: false
    color: "transparent"

    freeWidth: 320
    freeHeight: 112
    collapsedHeight: 44

    KM.HelloCardContent {
        id: content
        anchors.fill: parent
        window: root
    }
}
