// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Hover label for a dock icon. A popup is used instead of a child rectangle
// because the dock surface is exactly the size of the pill, so anything drawn
// above an icon would be clipped to the pill's top edge.
import QtQuick
import Quickshell
import qs.common as KM

PopupWindow {
    id: root

    property var anchorItem: null
    property string text: ""
    property bool open: false

    width: content.implicitWidth
    height: content.implicitHeight
    visible: root.open && root.text.length > 0
    color: "transparent"
    surfaceFormat.opaque: false
    grabFocus: false

    anchor.item: root.anchorItem
    anchor.rect.x: root.anchorItem
        ? Math.round((root.anchorItem.width - root.width) / 2) : 0
    anchor.rect.y: root.anchorItem ? -root.height - 6 : 0

    onVisibleChanged: {
        if (root.visible && root.anchorItem)
            root.anchor.updateAnchor();
    }
    onWidthChanged: {
        if (root.visible && root.anchorItem)
            root.anchor.updateAnchor();
    }
    onAnchorItemChanged: {
        if (root.visible && root.anchorItem)
            root.anchor.updateAnchor();
    }

    KM.DockTooltip {
        id: content
        anchors.fill: parent
        text: root.text
        shown: true
    }
}
