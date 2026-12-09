// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// One row in Krystal Files' left sidebar. It only displays and navigates; the
// explorer owns the current path so both sections stay in sync.
import QtQuick
import qs.common as KM

Item {
    id: link

    property var explorer: null
    property string label: ""
    property string iconText: ""
    property string iconSet: "mimetypes"
    property string iconName: ""
    property string targetPath: ""
    property bool active: explorer && explorer.currentPath === targetPath
    property bool reorderable: false
    property bool dragging: false

    width: parent.width
    height: 28

    KM.KrystalHoverBackplate {
        anchors.fill: parent
        radius: 6
        hovered: rowMouse.containsMouse
        active: link.active || link.dragging
    }

    Item {
        id: linkIcon
        anchors {
            left: parent.left
            leftMargin: KM.Metrics.spaceSm
            verticalCenter: parent.verticalCenter
        }
        width: 18
        height: 18

        KM.FileIcon {
            anchors.fill: parent
            visible: link.iconName !== ""
            iconSet: link.iconSet
            iconName: link.iconName
            fallback: link.iconText
        }

        Text {
            anchors.centerIn: parent
            visible: link.iconName === ""
            text: link.iconText
            color: KM.Palette.foreground
            opacity: 0.8
            font.pixelSize: 12
        }
    }

    Text {
        anchors {
            left: linkIcon.right
            leftMargin: KM.Metrics.spaceXs
            right: parent.right
            rightMargin: link.reorderable ? 26 : KM.Metrics.spaceSm
            verticalCenter: parent.verticalCenter
        }
        text: label
        elide: Text.ElideRight
        color: KM.Palette.foreground
        font.pixelSize: 12
    }

    Text {
        anchors {
            right: parent.right
            rightMargin: KM.Metrics.spaceSm
            verticalCenter: parent.verticalCenter
        }
        visible: link.reorderable
        text: "≡"
        color: KM.Palette.foreground
        opacity: link.dragging ? 0.9 : 0.45
        font {
            pixelSize: 14
            bold: true
        }
    }

    // Reorderable rows use the section's drag area so held rows can move over
    // their neighbours. Drives keep the simple click-to-open behaviour.
    MouseArea {
        id: rowMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: !link.reorderable
        onClicked: {
            if (explorer) explorer.openPath(targetPath);
        }
    }

    // Right-click does not interfere with press-and-hold reordering: the
    // pinned section's drag area only accepts the left button.
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.RightButton
        onClicked: function(mouse) {
            if (!explorer) return;
            const pos = mapToItem(explorer.surfaceItem, mouse.x, mouse.y);
            explorer.showLinkMenu(
                pos.x, pos.y, targetPath, label, link.reorderable
            );
        }
    }
}
