// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Icon for an installed application. Desktop entries use either a theme icon
// name or an absolute path; fall back to a neutral vector glyph when the
// theme has no icon for the entry.
import QtQuick
import Quickshell
import qs.common as KM

Item {
    id: root

    property string icon: ""
    property string desktopId: ""
    property string kind: "application"
    property real size: 24

    readonly property string imageSource: {
        const bundledAppIcon = KM.KrystalIcons.appIcon(root.desktopId);
        if (bundledAppIcon)
            return bundledAppIcon;
        if (!root.icon)
            return "";
        if (root.icon.startsWith("/"))
            return root.icon;
        const bundledIcon = KM.KrystalIcons.path(root.icon);
        return bundledIcon || Quickshell.iconPath(root.icon, true);
    }

    width: size
    height: size

    Image {
        id: image
        anchors.fill: parent
        source: root.imageSource
        asynchronous: true
        fillMode: Image.PreserveAspectCrop
        smooth: true
        visible: root.imageSource !== "" && status !== Image.Error
    }

    KM.DockIcon {
        anchors.fill: parent
        kind: root.kind
        visible: !image.visible
    }
}
