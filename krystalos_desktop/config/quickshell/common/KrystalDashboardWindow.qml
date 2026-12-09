// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Flat Dashboard window base for Light Mode.
import Quickshell
import QtQuick
import qs.common as KM

KrystalOverlayWindow {
    id: root

    open: KM.KrystalDockState.menu === "dashboard"
    panelFullscreen: true

    onCloseRequested: KM.KrystalDockState.close()

    KM.KrystalDashboard {
        anchors.fill: parent
    }
}
