// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// The Pinned sidebar pill. Unlike Drives, this list scrolls and can be
// reordered: press and hold a folder, then drag it over another row. The
// DelegateModel keeps the visual order without mutating the explorer's source
// list, so navigation always follows the folder's own path.
import QtQuick
import QtQml.Models
import qs.common as KM

Rectangle {
    id: section

    property string heading: ""
    property var items: []
    property var explorer: null

    // The parent anchors define the final width and height so the pill always
    // fills its half of the left column, even when the window is resized.
    implicitWidth: 168
    implicitHeight: 260
    radius: KM.Metrics.radius
    color: KM.Palette.glass ? KM.Palette.pillTint : KM.Palette.surface
    border {
        width: 1
        color: KM.Palette.pillBorder
    }

    function indexOfPath(path) {
        for (let i = 0; i < section.items.length; i++) {
            if (section.items[i].path === path) return i;
        }
        return -1;
    }

    function moveItem(from, to) {
        if (from < 0 || to < 0
            || from >= section.items.length || to >= section.items.length) {
            return;
        }
        visualModel.items.move(from, to);
    }

    Text {
        id: headingText
        anchors {
            top: parent.top
            left: parent.left
            right: parent.right
            topMargin: KM.Metrics.spaceSm
            leftMargin: KM.Metrics.spaceSm
            rightMargin: KM.Metrics.spaceSm
        }
        text: section.heading
        color: KM.Palette.foreground
        opacity: 0.6
        font {
            pixelSize: 10
            bold: true
        }
    }

    ListView {
        id: pinnedList
        anchors {
            top: headingText.bottom
            topMargin: KM.Metrics.spaceXs
            bottom: parent.bottom
            left: parent.left
            right: parent.right
            leftMargin: KM.Metrics.spaceSm
            rightMargin: KM.Metrics.spaceSm
            bottomMargin: KM.Metrics.spaceSm
        }
        width: parent.width
        clip: true
        interactive: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        spacing: 2
        cacheBuffer: 64

        model: DelegateModel {
            id: visualModel
            model: section.items
            delegate: pinnedDelegate
        }

        move: Transition {
            NumberAnimation {
                properties: "y"
                duration: KM.Metrics.animationMs
            }
        }
        moveDisplaced: Transition {
            NumberAnimation {
                properties: "y"
                duration: KM.Metrics.animationMs
            }
        }
    }

    Component {
        id: pinnedDelegate

        MouseArea {
            id: dragArea

            property bool held: false
            property bool dragged: false

            width: pinnedList.width
            height: 28
            z: held ? 10 : 0
            pressAndHoldInterval: 120
            drag.target: held ? row : undefined
            drag.axis: Drag.YAxis
            drag.smoothed: false

            onPressed: {
                held = false;
                dragged = false;
            }
            onPressAndHold: {
                held = true;
                dragged = true;
            }
            onPositionChanged: {
                if (held) dragged = true;
            }
            onReleased: held = false
            onClicked: {
                if (dragged) return;
                if (section.explorer) section.explorer.openPath(modelData.path);
            }
            onWheel: function(wheel) {
                const maxY = Math.max(0, pinnedList.contentHeight - pinnedList.height);
                pinnedList.contentY = Math.max(
                    0, Math.min(maxY, pinnedList.contentY - wheel.angleDelta.y)
                );
                wheel.accepted = true;
            }

            Rectangle {
                id: row

                width: dragArea.width
                height: dragArea.height
                z: dragArea.held ? 1 : 0
                color: "transparent"

                Drag.active: dragArea.held
                Drag.source: dragArea
                Drag.hotSpot.x: width / 2
                Drag.hotSpot.y: height / 2

                KM.FilesSideLink {
                    anchors.fill: parent
                    explorer: section.explorer
                    label: modelData.name
                    iconText: modelData.icon
                    iconSet: modelData.iconSet || "mimetypes"
                    iconName: modelData.iconName || ""
                    targetPath: modelData.path
                    reorderable: true
                    dragging: dragArea.held
                }
            }

            DropArea {
                anchors.fill: parent
                onEntered: function(drag) {
                    if (!drag.source) return;
                    visualModel.items.move(
                        drag.source.DelegateModel.itemsIndex,
                        dragArea.DelegateModel.itemsIndex
                    );
                }
            }
        }
    }
}
