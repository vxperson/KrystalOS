// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// One of the eight resize grips on a KrystalOS-owned window. In Normal Mode it
// follows the compositor's global cursor so a moving edge cannot chase its own
// pointer; Light Mode accumulates local deltas instead.
import Quickshell
import QtQuick
import qs.common as KM

MouseArea {
    id: handle

    property string edges: ""
    property var targetWindow: null
    property bool resizing: false
    property bool globalResize: false
    property int originFreeX: 0
    property int originFreeY: 0
    property int originFreeWidth: 0
    property int originFreeHeight: 0
    property int originCursorX: 0
    property int originCursorY: 0
    property int pointerX: 0
    property int pointerY: 0
    property int accumX: 0
    property int accumY: 0

    acceptedButtons: Qt.LeftButton
    hoverEnabled: true
    z: 5
    enabled: targetWindow && targetWindow.resizable
        && !targetWindow.maximized && !targetWindow.collapsed

    cursorShape: {
        if (edges === "left" || edges === "right") return Qt.SizeHorCursor;
        if (edges === "top" || edges === "bottom") return Qt.SizeVerCursor;
        if (edges === "topleft" || edges === "bottomright")
            return Qt.SizeFDiagCursor;
        return Qt.SizeBDiagCursor;
    }

    function has(edge) { return edges.indexOf(edge) >= 0; }

    function applyResize(dx, dy) {
        let x = handle.originFreeX;
        let y = handle.originFreeY;
        let w = handle.originFreeWidth;
        let h = handle.originFreeHeight;

        if (handle.has("left")) {
            x += dx;
            w -= dx;
        }
        if (handle.has("right")) w += dx;
        if (handle.has("top")) {
            y += dy;
            h -= dy;
        }
        if (handle.has("bottom")) h += dy;

        if (w < targetWindow.minimumWidth) {
            if (handle.has("left")) x -= targetWindow.minimumWidth - w;
            w = targetWindow.minimumWidth;
        }
        if (h < targetWindow.minimumHeight) {
            if (handle.has("top")) y -= targetWindow.minimumHeight - h;
            h = targetWindow.minimumHeight;
        }

        if (targetWindow.screen) {
            const right = x + w;
            if (right > targetWindow.screen.width) {
                const over = right - targetWindow.screen.width;
                w -= over;
                if (handle.has("left")) x -= over;
            }
            const bottom = y + h;
            if (bottom > targetWindow.screen.height) {
                const over = bottom - targetWindow.screen.height;
                h -= over;
                if (handle.has("top")) y -= over;
            }
        }

        targetWindow.queueResize(
            Math.round(Math.max(0, x)),
            Math.round(Math.max(0, y)),
            Math.round(w),
            Math.round(h)
        );
    }

    function followCursor() {
        if (!handle.resizing || !handle.globalResize) return;
        handle.applyResize(
            KM.WindowModel.cursorX - handle.originCursorX,
            KM.WindowModel.cursorY - handle.originCursorY
        );
    }

    Connections {
        target: KM.WindowModel
        function onCursorXChanged() { handle.followCursor(); }
        function onCursorYChanged() { handle.followCursor(); }
    }

    onPressed: mouse => {
        if (!targetWindow || mouse.button !== Qt.LeftButton) return;
        handle.originFreeX = targetWindow.freeX;
        handle.originFreeY = targetWindow.freeY;
        handle.originFreeWidth = targetWindow.freeWidth;
        handle.originFreeHeight = targetWindow.freeHeight;
        handle.globalResize = KM.Environment.glass
            && KM.WindowModel.bridgeEnabled;
        handle.originCursorX = KM.WindowModel.cursorX;
        handle.originCursorY = KM.WindowModel.cursorY;
        handle.pointerX = mouse.x;
        handle.pointerY = mouse.y;
        handle.accumX = 0;
        handle.accumY = 0;
        handle.resizing = true;
        targetWindow.resizing = true;
        mouse.accepted = true;
    }

    onPositionChanged: mouse => {
        if (!handle.resizing || handle.globalResize) return;
        handle.accumX += mouse.x - handle.pointerX;
        handle.accumY += mouse.y - handle.pointerY;
        handle.pointerX = mouse.x;
        handle.pointerY = mouse.y;
        handle.applyResize(handle.accumX, handle.accumY);
    }

    onReleased: {
        handle.resizing = false;
        if (targetWindow) targetWindow.resizing = false;
    }
    onCanceled: {
        handle.resizing = false;
        if (targetWindow) targetWindow.resizing = false;
    }
}
