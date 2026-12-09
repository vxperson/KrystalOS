// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Calendar and quick-action popups. The full-screen layer surface owns its own
// outside-click dismissal so the card's buttons stay clickable. The reveal uses
// the cyan1de PopupSurface motion and slides the card back under the panel.
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.common as KM

PanelWindow {
    id: root

    property var modelData
    screen: modelData

    readonly property string requestedKind: KM.KrystalDockState.panelPopup
    readonly property bool requestedShown: requestedKind === "calendar"
        || requestedKind === "actions"

    property string activeKind: ""
    property bool closing: false
    property real reveal: 0

    readonly property bool calendar: activeKind === "calendar"
    readonly property bool actions: activeKind === "actions"

    visible: root.requestedShown || root.closing
    aboveWindows: true
    exclusionMode: ExclusionMode.Ignore
    focusable: false
    surfaceFormat.opaque: false
    color: "transparent"

    anchors {
        left: true
        right: true
        top: true
        bottom: true
    }

    Behavior on reveal {
        NumberAnimation {
            duration: root.closing
                ? KM.KrystalPanelTheme.motionFast
                : KM.KrystalPanelTheme.motionBase
            easing.type: Easing.OutCubic
        }
    }

    Timer {
        id: closeTimer
        interval: KM.KrystalPanelTheme.motionFast + 20
        repeat: false
        onTriggered: {
            root.closing = false;
            root.activeKind = "";
        }
    }

    onRequestedKindChanged: {
        const show = root.requestedKind === "calendar"
            || root.requestedKind === "actions";
        if (show) {
            closeTimer.stop();
            const reopening = root.activeKind === "" || root.closing;
            root.closing = false;
            root.activeKind = root.requestedKind;
            if (reopening) {
                root.reveal = 0;
                Qt.callLater(() => {
                    if (root.requestedKind === "calendar"
                            || root.requestedKind === "actions")
                        root.reveal = 1;
                });
            } else {
                root.reveal = 1;
            }
        } else if (root.activeKind !== "") {
            root.closing = true;
            root.reveal = 0;
            closeTimer.restart();
        }
    }

    BackgroundEffect.blurRegion: KM.Palette.glass ? popupBlur : null

    Region {
        id: popupBlur
        item: popupPanel
        radius: popupPanel.radius
    }

    // Clicks outside the card dismiss the popup; the card is declared after this
    // area so its controls win the input hit test.
    MouseArea {
        anchors.fill: parent
        onPressed: KM.KrystalDockState.closePanelPopup()
    }

    Rectangle {
        id: popupPanel
        x: root.actions
            ? parent.width - width - KM.KrystalPanelTheme.sideMargin
            : Math.round((parent.width - width) / 2)
        y: KM.KrystalPanelTheme.edge === "bottom"
            ? parent.height - height - KM.KrystalPanelTheme.panelHeight - 10
            : KM.KrystalPanelTheme.panelHeight + 10
        width: root.calendar
            ? KM.KrystalPanelTheme.calendarWidth : 360
        height: root.calendar
            ? KM.KrystalPanelTheme.calendarHeight : 380
        radius: KM.KrystalPanelTheme.pillRadius
        color: KM.Palette.glass
            ? (KM.KrystalTheme.light ? "#e6f5f6f8" : "#c711141b")
            : KM.Palette.surface
        border {
            width: 1
            color: KM.KrystalPanelTheme.pillBorder
        }
        opacity: root.reveal
        scale: KM.KrystalPanelTheme.motionEnterScale
            + (1 - KM.KrystalPanelTheme.motionEnterScale) * root.reveal
        transform: Translate {
            y: (KM.KrystalPanelTheme.edge === "bottom" ? 1 : -1)
                * (1 - root.reveal) * KM.KrystalPanelTheme.motionEnterOffset
        }

        KM.KrystalCalendarPopup {
            anchors.centerIn: parent
            visible: root.calendar
            width: root.calendar
                ? KM.KrystalPanelTheme.calendarWidth : 0
            height: root.calendar
                ? KM.KrystalPanelTheme.calendarHeight : 0
        }

        KM.KrystalPanelActionsPopup {
            anchors.centerIn: parent
            visible: root.actions
        }
    }
}
