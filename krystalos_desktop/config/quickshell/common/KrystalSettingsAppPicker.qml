// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Default-application picker. The list comes from the real installed desktop
// entries; "System default" clears the override.
import QtQuick
import Quickshell
import qs.common as KM

Item {
    id: root

    property string label: ""
    property string description: ""
    property string value: ""

    signal selected(string value)

    implicitHeight: 46
    width: parent ? parent.width : 0

    readonly property var choices: {
        const out = [{name: "System default", id: ""}];
        const apps = KM.KrystalAppModel.apps || [];
        for (let i = 0; i < apps.length; i++)
            out.push({ name: apps[i].name, id: apps[i].id });
        return out;
    }

    function labelFor(id) {
        if (!id)
            return "System default";
        for (let i = 0; i < root.choices.length; i++) {
            if (root.choices[i].id === id)
                return root.choices[i].name;
        }
        return id;
    }

    Column {
        anchors {
            left: parent.left
            right: button.left
            rightMargin: KM.Metrics.spaceMd
            verticalCenter: parent.verticalCenter
        }
        spacing: 2

        Text {
            text: root.label
            color: KM.Palette.foreground
            font.pixelSize: 12
        }
        Text {
            text: root.description
            color: KM.Palette.foreground
            opacity: 0.55
            font.pixelSize: 9
            visible: text.length > 0
        }
    }

    Rectangle {
        id: button
        anchors {
            right: parent.right
            verticalCenter: parent.verticalCenter
        }
        width: 200
        height: 30
        radius: 8
        color: buttonMouse.containsMouse
            ? KM.Palette.controlHover : KM.Palette.controlHover
        border {
            width: 1
            color: buttonMouse.containsMouse
                ? KM.Palette.accent : KM.Palette.pillBorder
        }

        Text {
            anchors {
                left: parent.left
                leftMargin: 9
                right: chevron.left
                rightMargin: 6
                verticalCenter: parent.verticalCenter
            }
            text: root.labelFor(root.value)
            color: KM.Palette.foreground
            font.pixelSize: 10
            elide: Text.ElideRight
        }

        Text {
            id: chevron
            anchors {
                right: parent.right
                rightMargin: 8
                verticalCenter: parent.verticalCenter
            }
            text: "▾"
            color: KM.Palette.foreground
            opacity: 0.6
            font.pixelSize: 10
        }

        MouseArea {
            id: buttonMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: {
                popup.openFor(root, root.choices, root.value);
            }
        }
    }

    KrystalSettingsAppPickerPopup {
        id: popup
        onPicked: id => {
            root.value = id;
            root.selected(id);
        }
    }
}
