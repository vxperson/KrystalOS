// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode Krystal Viewer: a KWin-managed toplevel with native decorations and
// KWin-driven move/resize/animation. Its whole surface takes part in backdrop
// blur, like Krystal Terminal and Krystal Files.
import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.common as KM

KM.DecoratedWindow {
    id: root

    property var modelData
    property int sessionId: model.sessionId
    property string filePath: model.path
    property string viewerKind: model.kind

    screen: model.screen || (Quickshell.screens.length ? Quickshell.screens[0] : null)
    appId: "viewer"

    function name() {
        const trimmed = String(root.filePath || "").replace(/\/+$/, "");
        return trimmed.split("/").pop() || trimmed || "Krystal Viewer";
    }

    title: "Krystal Viewer — " + root.name()
    minimumSize: Qt.size(420, 280)
    implicitWidth: root.viewerKind === "video" ? 880 : 760
    implicitHeight: root.viewerKind === "text" ? 520 : 480

    readonly property alias viewerItem: content.viewerItem
    readonly property alias surfaceItem: content.surfaceItem

    BackgroundEffect.blurRegion: KM.Palette.glass ? blurRegion : null

    Region {
        id: blurRegion
        item: root.viewerItem
        radius: root.viewerItem.radius
    }

    KM.KrystalViewerContent {
        id: content
        anchors.fill: parent
        window: root
        filePath: root.filePath
        kind: root.viewerKind
    }

    // Give KWin a moment to run its close animation before the session row is
    // removed and this toplevel is destroyed.
    Timer {
        id: closeTimer
        interval: KM.Metrics.animationMs
        onTriggered: KM.Viewer.close(root.sessionId)
    }

    onIsClosedChanged: {
        if (root.isClosed) closeTimer.start();
    }
}
