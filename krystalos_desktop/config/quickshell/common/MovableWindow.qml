// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Base for KrystalOS-owned PanelWindows. Wayland layer-shell windows are placed
// by anchors and margins, so dragging updates the anchored margins instead of
// the window's x/y. Resizing changes the stored free size and, for left/top
// edges, the stored position as well. Keeping this in one component gives
// every future KrystalOS app the same movement, resize and window-animation
// behaviour without a compositor-specific grab.
import Quickshell
import QtQuick
import qs.common as KM

PanelWindow {
    id: root

    // Last unmaximized position and size, relative to the screen's top-left.
    property int freeX: KM.Metrics.spaceLg * 3
    property int freeY: KM.Metrics.spaceLg * 3
    property int freeWidth: 320
    property int freeHeight: 112
    property int collapsedHeight: KM.Metrics.barHeight
    property int minimumWidth: 240
    property int minimumHeight: 120

    property bool movable: true
    property bool resizable: true
    property bool resizing: false
    property bool maximized: false
    // Persistent app windows wait for their Start shortcut. Viewer sessions
    // are created on demand and do not need this flag.
    property bool startsClosed: false
    property bool collapsed: false
    property bool closed: root.startsClosed
    readonly property bool minimized: root.collapsed
    readonly property bool isClosed: root.closed
    property bool nativeDecorations: false

    // Shared with DecoratedWindow so Start shortcuts restore the same app in
    // both modes without duplicating window-state code in every content view.
    property string appId: ""

    // Animation state. KWin animates its own windows with a short scale/fade
    // for open and close and an eased geometry change for maximize/restore.
    // Layer-shell surfaces are not managed by KWin, so the same timing is
    // reproduced here instead of adding a second compositor surface.
    property bool animateGeometry: false
    property real windowOpacity: 1
    property real windowScale: 1
    readonly property int windowAnimationMs: KM.Metrics.animationMs

    // Resize updates arrive from the compositor faster than a layer-shell
    // surface can be committed. Coalesce them to one geometry change per frame
    // instead of resizing the surface for every pointer event.
    property int pendingX: 0
    property int pendingY: 0
    property int pendingWidth: 0
    property int pendingHeight: 0
    readonly property int resizeFrameMs: 16

    // Actual margins/size. They differ from the stored free values only while
    // maximized, which lets Behavior animate maximize and restore smoothly.
    property int currentX: root.maximized ? 0 : root.freeX
    property int currentY: root.maximized ? 0 : root.freeY
    property int currentWidth: root.maximized
        ? (screen ? screen.width : root.freeWidth) : root.freeWidth
    property int currentHeight: root.maximized
        ? (screen ? screen.height : root.freeHeight)
        : (root.collapsed ? root.collapsedHeight : root.freeHeight)

    anchors {
        top: true
        left: true
    }
    margins {
        top: root.currentY
        left: root.currentX
    }

    implicitWidth: root.currentWidth
    implicitHeight: root.currentHeight

    visible: !root.startsClosed
    focusable: true

    onScreenChanged: {
        // A different output can be smaller than the stored position/size.
        if (!root.maximized) {
            root.moveTo(root.freeX, root.freeY);
            root.clampSize();
        }
    }

    Connections {
        target: KM.KrystalNativeApps
        function onLaunchRequested(id) {
            if (id !== root.appId || !root.appId) return;
            root.closed = false;
            root.collapsed = false;
            root.visible = true;
            // The layer-shell surface already exists, so focus and raise it
            // instead of silently re-showing a window behind the launcher.
            if (root.requestActivate) root.requestActivate();
        }
        function onRaiseRequested(id) {
            if (id !== root.appId || !root.appId) return;
            root.closed = false;
            root.collapsed = false;
            root.visible = true;
            if (root.requestActivate) root.requestActivate();
        }
    }

    onClosedChanged: {
        if (root.closed) {
            root.resizing = false;
            closeAnimation.start();
            return;
        }
        root.windowOpacity = 0;
        root.windowScale = 0.96;
        root.visible = true;
        openAnimation.start();
    }

    function moveTo(x, y) {
        if (!screen) return;

        const maxX = Math.max(0, screen.width - root.currentWidth);
        const maxY = Math.max(0, screen.height - root.currentHeight);
        root.freeX = Math.round(Math.max(0, Math.min(maxX, x)));
        root.freeY = Math.round(Math.max(0, Math.min(maxY, y)));
    }

    function clampSize() {
        if (!screen) return;
        const maxWidth = Math.max(root.minimumWidth, screen.width - root.freeX);
        const maxHeight = Math.max(root.minimumHeight, screen.height - root.freeY);
        root.freeWidth = Math.round(Math.max(
            Math.min(root.minimumWidth, maxWidth), Math.min(root.freeWidth, maxWidth)
        ));
        root.freeHeight = Math.round(Math.max(
            Math.min(root.minimumHeight, maxHeight),
            Math.min(root.freeHeight, maxHeight)
        ));
    }

    function queueResize(x, y, width, height) {
        root.pendingX = x;
        root.pendingY = y;
        root.pendingWidth = width;
        root.pendingHeight = height;
        if (!resizeTimer.running) resizeTimer.start();
    }

    function commitResize() {
        root.freeX = root.pendingX;
        root.freeY = root.pendingY;
        root.freeWidth = root.pendingWidth;
        root.freeHeight = root.pendingHeight;
    }

    function requestClose() {
        root.closed = true;
    }

    function toggleMaximize() {
        root.animateGeometry = true;
        root.maximized = !root.maximized;
        geometryTimer.restart();
    }

    function toggleMinimize() {
        root.animateGeometry = true;
        root.collapsed = !root.collapsed;
        geometryTimer.restart();
    }

    Timer {
        id: geometryTimer
        interval: root.windowAnimationMs + 40
        onTriggered: root.animateGeometry = false
    }

    Timer {
        id: resizeTimer
        interval: root.resizeFrameMs
        repeat: false
        onTriggered: root.commitResize()
    }

    Behavior on currentX {
        enabled: root.animateGeometry
        NumberAnimation {
            duration: root.windowAnimationMs
            easing.type: Easing.InOutQuad
        }
    }
    Behavior on currentY {
        enabled: root.animateGeometry
        NumberAnimation {
            duration: root.windowAnimationMs
            easing.type: Easing.InOutQuad
        }
    }
    Behavior on currentWidth {
        enabled: root.animateGeometry
        NumberAnimation {
            duration: root.windowAnimationMs
            easing.type: Easing.InOutQuad
        }
    }
    Behavior on currentHeight {
        enabled: root.animateGeometry
        NumberAnimation {
            duration: root.windowAnimationMs
            easing.type: Easing.InOutQuad
        }
    }

    ParallelAnimation {
        id: openAnimation
        PropertyAnimation {
            target: root
            property: "windowOpacity"
            from: 0
            to: 1
            duration: root.windowAnimationMs
            easing.type: Easing.OutQuad
        }
        PropertyAnimation {
            target: root
            property: "windowScale"
            from: 0.96
            to: 1
            duration: root.windowAnimationMs
            easing.type: Easing.OutQuad
        }
    }

    ParallelAnimation {
        id: closeAnimation
        PropertyAnimation {
            target: root
            property: "windowOpacity"
            to: 0
            duration: Math.round(root.windowAnimationMs * 0.7)
            easing.type: Easing.InQuad
        }
        PropertyAnimation {
            target: root
            property: "windowScale"
            to: 0.92
            duration: Math.round(root.windowAnimationMs * 0.7)
            easing.type: Easing.InQuad
        }
        onFinished: root.visible = false
    }

    // Declared before derived content so controls and text stay above it.
    MouseArea {
        id: dragArea
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton
        hoverEnabled: true
        enabled: root.movable && !root.maximized
        cursorShape: !enabled ? Qt.ArrowCursor
            : pressed ? Qt.ClosedHandCursor
            : Qt.OpenHandCursor

        property bool dragging: false
        property bool globalDrag: false
        property int originX: 0
        property int originY: 0
        property int cursorX: 0
        property int cursorY: 0
        property int pointerX: 0
        property int pointerY: 0

        function followCursor() {
            if (!dragArea.dragging || !dragArea.globalDrag) return;
            root.moveTo(
                dragArea.originX + KM.WindowModel.cursorX - dragArea.cursorX,
                dragArea.originY + KM.WindowModel.cursorY - dragArea.cursorY
            );
        }

        onPressed: mouse => {
            if (mouse.button !== Qt.LeftButton) return;
            dragArea.originX = root.freeX;
            dragArea.originY = root.freeY;
            dragArea.globalDrag = KM.Environment.glass
                && KM.WindowModel.bridgeEnabled;
            dragArea.dragging = true;
            if (dragArea.globalDrag) {
                dragArea.cursorX = KM.WindowModel.cursorX;
                dragArea.cursorY = KM.WindowModel.cursorY;
            } else {
                dragArea.pointerX = mouse.x;
                dragArea.pointerY = mouse.y;
            }
            mouse.accepted = true;
        }

        // Ignore local motion in the bridged case: this surface is moving, so
        // its local pointer coordinates are not a stable drag reference.
        onPositionChanged: mouse => {
            if (!pressed || dragArea.globalDrag) return;

            // Fallback for compositors without a cursor bridge. mouse.x/y are
            // surface-local, so each step is added to the current position.
            root.moveTo(
                root.freeX + mouse.x - dragArea.pointerX,
                root.freeY + mouse.y - dragArea.pointerY
            );
        }

        onReleased: dragArea.dragging = false
        onCanceled: dragArea.dragging = false
    }

    KM.ResizeHandle {
        edges: "left"
        targetWindow: root
        anchors {
            left: parent.left
            top: parent.top
            bottom: parent.bottom
        }
        width: 6
    }
    KM.ResizeHandle {
        edges: "right"
        targetWindow: root
        anchors {
            right: parent.right
            top: parent.top
            bottom: parent.bottom
        }
        width: 6
    }
    KM.ResizeHandle {
        edges: "top"
        targetWindow: root
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
            leftMargin: 14
            rightMargin: 14
        }
        height: 6
    }
    KM.ResizeHandle {
        edges: "bottom"
        targetWindow: root
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            leftMargin: 14
            rightMargin: 14
        }
        height: 6
    }
    KM.ResizeHandle {
        edges: "topleft"
        targetWindow: root
        anchors {
            top: parent.top
            left: parent.left
        }
        width: 14
        height: 14
        z: 6
    }
    KM.ResizeHandle {
        edges: "topright"
        targetWindow: root
        anchors {
            top: parent.top
            right: parent.right
        }
        width: 14
        height: 14
        z: 6
    }
    KM.ResizeHandle {
        edges: "bottomleft"
        targetWindow: root
        anchors {
            bottom: parent.bottom
            left: parent.left
        }
        width: 14
        height: 14
        z: 6
    }
    KM.ResizeHandle {
        edges: "bottomright"
        targetWindow: root
        anchors {
            bottom: parent.bottom
            right: parent.right
        }
        width: 14
        height: 14
        z: 6
    }

    // Cursor updates arrive from the compositor, not from this moving window,
    // so they cannot feed back into the position being dragged.
    Connections {
        target: KM.WindowModel
        function onCursorXChanged() { dragArea.followCursor(); }
        function onCursorYChanged() { dragArea.followCursor(); }
    }
}
