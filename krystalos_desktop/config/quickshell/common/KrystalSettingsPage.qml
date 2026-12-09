// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Shared content column for Krystal Settings. The title and description are
// surfaced by the shell header, so the page itself starts directly with cards.
import QtQuick
import qs.common as KM

Column {
    id: root

    property string title: ""
    property string description: ""
    default property alias content: body.data

    width: parent ? parent.width : 0
    spacing: 14

    Column {
        id: body
        width: parent.width
        spacing: 14
    }
}
