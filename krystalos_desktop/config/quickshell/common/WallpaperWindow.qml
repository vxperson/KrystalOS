// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Full-screen background layer. It sits below normal windows so the hello
// card can be tested against real artwork — the point of the liquid glass
// check — without adding a compositor-specific wallpaper helper.
import Quickshell
import QtQml
import QtQuick
import qs.common as KM

PanelWindow {
    id: root
    // Variants assigns modelData after construction; see HelloCardWindow.
    property var modelData
    screen: modelData

    aboveWindows: false
    exclusionMode: ExclusionMode.Ignore

    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    color: KM.Palette.background

    Image {
        anchors.fill: parent
        // Read the override map directly so switching the wallpaper from
        // Settings updates this surface immediately.
        source: {
            const overrides = KM.KrystalIcons.wallpaperOverrides;
            const mode = KM.KrystalTheme.light ? "light" : "normal";
            return overrides[mode] || KM.KrystalIcons.wallpaper(mode);
        }
        fillMode: KM.KrystalIcons.wallpaperMode === "fit"
            ? Image.PreserveAspectFit
            : (KM.KrystalIcons.wallpaperMode === "stretch"
                ? Image.Stretch : Image.PreserveAspectCrop)
        asynchronous: true
        cache: false
    }

    Component.onCompleted: {
        console.log('[KrystalOS] wallpaper created');
    }
}
