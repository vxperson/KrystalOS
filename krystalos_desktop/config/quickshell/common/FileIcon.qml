// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Theme icon shown to the left of a file or folder name. Falls back to a text
// glyph if the active icon theme does not provide the requested icon.
import QtQuick
import qs.common as KM

Item {
    id: fileIcon

    property string name: ""
    property bool isDir: false
    property string iconSet: "mimetypes"
    property string iconName: ""
    property string fallback: ""

    readonly property string source: fileIcon.iconName
        ? KM.FileIcons.path(fileIcon.iconSet, fileIcon.iconName)
        : KM.FileIcons.forFile(fileIcon.name, fileIcon.isDir)

    width: 18
    height: 18

    Image {
        id: image
        anchors.fill: parent
        source: fileIcon.source
        sourceSize {
            width: 36
            height: 36
        }
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: true
    }

    Text {
        anchors.centerIn: parent
        visible: image.status !== Image.Ready && fileIcon.fallback !== ""
        text: fileIcon.fallback
        color: KM.Palette.foreground
        opacity: 0.8
        font.pixelSize: 12
    }
}
