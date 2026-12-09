// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// KrystalOS-owned icon. Defaults come from KrystalIcons; the vector glyph in
// DockIcon remains only as a fallback when an icon has no bundled artwork.
import QtQuick
import qs.common as KM

Item {
    id: root

    property string name: "start"
    property string desktopId: ""
    property real size: 24
    property color iconColor: KM.Palette.foreground

    readonly property string source: {
        const fromDesktop = root.desktopId ? KM.KrystalIcons.appIcon(root.desktopId) : "";
        return fromDesktop || KM.KrystalIcons.path(root.name);
    }

    readonly property string fallbackKind: {
        switch (root.name) {
        case "krystalos":
        case "startmenu":
            return "start";
        case "settings":
        case "store":
            return "application";
        default:
            return root.name;
        }
    }

    width: size
    height: size

    Image {
        id: image
        anchors.fill: parent
        source: root.source
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        smooth: true
        visible: root.source !== "" && status !== Image.Error
    }

    KM.DockIcon {
        anchors.fill: parent
        kind: root.fallbackKind
        iconColor: root.iconColor
        visible: !image.visible
    }
}
