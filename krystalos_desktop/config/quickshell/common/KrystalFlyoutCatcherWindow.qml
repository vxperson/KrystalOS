// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Transparent input layer for Start and Search. It exists only while one of
// those flyouts is open, so a click anywhere outside the flyout or the dock
// closes the menu. It does not draw anything and is created before the flyouts
// and dock, which therefore stay above it in stacking order.
import QtQuick
import Quickshell
import qs.common as KM

PanelWindow {
    id: root

    property var modelData
    screen: modelData

    visible: KM.KrystalDockState.menu === "start"
        || KM.KrystalDockState.menu === "search"
        || KM.KrystalDockState.dockContextOpen

    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    surfaceFormat.opaque: false
    color: "transparent"

    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    MouseArea {
        anchors.fill: parent
        onPressed: {
            KM.KrystalDockState.close();
            KM.KrystalDockState.closeDockContext();
        }
    }
}
