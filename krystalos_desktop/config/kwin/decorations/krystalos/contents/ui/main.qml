// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Native KWin decoration for foreign windows in KrystalOS's normal mode.
// Being part of the window frame means KWin handles dragging, stacking and
// geometry itself: no overlay layershell surfaces that can float above the
// wrong window or vibrate while being moved.
import QtQuick
import QtQuick.Shapes
import org.kde.kirigami 2.20 as Kirigami
import org.kde.kwin.decoration
import org.kde.ksvg

Decoration {
    id: root

    // KWin exposes the active colour scheme through DecorationOptions. The
    // session writes a KrystalOS scheme whose title-bar colour carries the
    // transparency alpha, so light/dark and glass/opaque switch live without a
    // per-window settings file.
    // The session writes a tiny JSON file on every appearance change. Reading
    // it on a short timer keeps title bars live: KWin's decoration palette is
    // cached for the lifetime of a decoration, so palette updates alone never
    // reached already-open windows.
    property var titleTheme: ({
        glass: true,
        light: false,
        tint: "#14ffffff",
        pill: "#1fffffff",
        border: "#2bffffff",
        pillBorder: "#33ffffff",
        foreground: "#e6edf3",
        hover: "#29ffffff",
        pressed: "#3dffffff"
    })
    readonly property string themePath:
        "file:///tmp/krystalos-titlebar-theme.json"

    function readTitlebarTheme() {
        if (root.themePath === "")
            return;
        const xhr = new XMLHttpRequest();
        try {
            xhr.open("GET", root.themePath, false);
            xhr.send(null);
            if (xhr.responseText)
                root.titleTheme = JSON.parse(xhr.responseText);
        } catch (e) {
            // Keep the previous theme if the file is mid-write.
        }
    }

    Timer {
        interval: 500
        repeat: true
        running: true
        onTriggered: root.readTitlebarTheme()
    }

    readonly property int barHeight: 36
    readonly property color tint: titleTheme.tint
    readonly property bool glass: titleTheme.glass === true
    readonly property bool lightTheme: titleTheme.light === true
    readonly property color borderTint: titleTheme.border
    readonly property color pillTint: titleTheme.pill
    readonly property color pillBorder: titleTheme.pillBorder
    readonly property color foreground: titleTheme.foreground
    readonly property color hoverTint: titleTheme.hover
    readonly property color pressedTint: titleTheme.pressed
    readonly property color dangerHover: "#a8342e"
    readonly property color dangerPressed: "#d94a42"

    // Native KrystalOS windows are Quickshell toplevels, so KWin cannot infer a
    // themed icon from their app id. Resolve their bundled artwork from the
    // title instead; foreign windows keep using the client-provided icon.
    readonly property string krystalAppIcon: {
        const caption = String(decoration.client.caption || "");
        if (caption.indexOf("Krystal Terminal") === 0) return "krystalterminal.png";
        if (caption.indexOf("Krystal Files") === 0) return "krystalfiles.png";
        if (caption.indexOf("Krystal Calculator") === 0) return "krystalcalculator.png";
        if (caption.indexOf("Krystal Viewer") === 0) return "krystalviewer.png";
        return "";
    }

    // KWin only resolves a decoration blur region when the theme opts in and
    // exposes a QRegion. FrameSvg's mask() gives us one from the packaged
    // nine-slice SVG, so the glass title bar gets the same backdrop blur as
    // the hello card without a second layershell surface.
    property bool supportsMask: true
    property var decorationMask: null
    property FrameSvg blurMask: FrameSvg {
        id: blurMaskSource
        imagePath: Qt.resolvedUrl("mask.svg").toString()
        // Rounded top corners, square bottom edge.
        enabledBorders: FrameSvg.TopBorder | FrameSvg.LeftBorder | FrameSvg.RightBorder
    }

    function refreshBlurMask() {
        if (!root.glass || root.width <= 0) {
            decorationMask = null;
            return;
        }
        blurMaskSource.resizeFrame(Qt.size(root.width, barHeight));
        decorationMask = blurMaskSource.mask();
    }

    Connections {
        target: root
        function onWidthChanged() { root.refreshBlurMask() }
        function onGlassChanged() { root.refreshBlurMask() }
    }
    Connections {
        target: options
        function onColorsChanged() { root.refreshBlurMask() }
    }
    Connections {
        target: blurMaskSource
        function onStatusChanged() { root.refreshBlurMask() }
    }

    alpha: true
    Component.onCompleted: {
        root.readTitlebarTheme();
        // setBorders() clears the side and bottom borders while leaving the
        // title border intact. The setLeft/setRight helpers are not exposed
        // to QML, so assigning them directly would silently break the theme.
        borders.setBorders(0);
        borders.setTitle(barHeight);
        // Maximized windows use maximizedBorders instead of borders. Keeping
        // its top border at barHeight is what keeps the title strip inside the
        // frame instead of being clipped away by KWin.
        maximizedBorders.setBorders(0);
        maximizedBorders.setTitle(barHeight);
        extendedBorders.setAllBorders(0);
    }

    // Only the title strip is visible. Side/bottom borders are zero so the
    // window's own rounded corners stay intact.
    Item {
        id: titleRow
        anchors {
            left: parent.left
            right: parent.right
            top: parent.top
        }
        height: barHeight

        // Only the top corners curve. The lower half is square so the bar reads
        // as part of the window, not a floating pill.
        Shape {
            id: barShape
            anchors.fill: parent
            antialiasing: true
            ShapePath {
                fillColor: root.tint
                strokeColor: root.borderTint
                strokeWidth: 1
                PathSvg {
                    path: `M 0 12 A 12 12 0 0 1 12 0 `
                        + `L ${titleRow.width - 12} 0 `
                        + `A 12 12 0 0 1 ${titleRow.width} 12 `
                        + `L ${titleRow.width} ${titleRow.height} `
                        + `L 0 ${titleRow.height} Z`
                }
            }
        }

        // Application icon, immediately followed by the window title. KrystalOS
        // apps use their bundled PNG; everything else keeps KWin's icon.
        Item {
            id: iconSlot
            anchors {
                left: parent.left
                leftMargin: 12
                verticalCenter: parent.verticalCenter
            }
            width: 26
            height: 26

            Kirigami.Icon {
                anchors.fill: parent
                visible: root.krystalAppIcon === ""
                source: decoration.client.icon
            }

            Image {
                anchors.fill: parent
                visible: root.krystalAppIcon !== ""
                source: root.krystalAppIcon !== ""
                    ? "file:///etc/xdg/quickshell/icons/" + root.krystalAppIcon : ""
                sourceSize: Qt.size(26, 26)
                fillMode: Image.PreserveAspectCrop
                smooth: true
            }
        }

        Text {
            anchors {
                left: iconSlot.right
                leftMargin: 8
                right: controls.left
                rightMargin: 8
                verticalCenter: parent.verticalCenter
            }
            text: decoration.client.caption
            color: root.foreground
            opacity: decoration.client.active ? 1 : 0.82
            elide: Text.ElideRight
            font {
                pixelSize: 13
                bold: true
            }
            renderType: Text.NativeRendering
        }

        // Three controls in their own glass pill, ordered minimize, maximize,
        // close. DecorationButton handles the KWin action itself.
        Item {
            id: controls
            anchors {
                right: parent.right
                rightMargin: 8
                verticalCenter: parent.verticalCenter
            }
            // Keep the pill size explicit. Deriving it from its own child
            // would be a binding loop and collapse the control group to zero.
            width: 84
            height: 30

            Rectangle {
                id: pill
                anchors.fill: parent
                radius: 12
                color: root.pillTint
                border.width: 1
                border.color: root.pillBorder
            }

            Row {
                anchors.centerIn: parent
                spacing: 2

                KrystalButton {
                    buttonType: DecorationOptions.DecorationButtonMinimize
                    glyph: "minimize"
                    foreground: root.foreground
                    hoverTint: root.hoverTint
                    pressedTint: root.pressedTint
                    dangerHover: root.dangerHover
                    dangerPressed: root.dangerPressed
                }
                KrystalButton {
                    buttonType: DecorationOptions.DecorationButtonMaximizeRestore
                    glyph: "maximize"
                    foreground: root.foreground
                    hoverTint: root.hoverTint
                    pressedTint: root.pressedTint
                    dangerHover: root.dangerHover
                    dangerPressed: root.dangerPressed
                }
                KrystalButton {
                    buttonType: DecorationOptions.DecorationButtonClose
                    glyph: "close"
                    foreground: root.foreground
                    hoverTint: root.hoverTint
                    pressedTint: root.pressedTint
                    dangerHover: root.dangerHover
                    dangerPressed: root.dangerPressed
                }
            }
        }

        Component.onCompleted: decoration.installTitleItem(titleRow)
    }
}
