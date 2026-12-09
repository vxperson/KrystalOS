// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Inline accent picker: preset swatches, an HSV saturation/value square, a
// hue slider and a hex field. Emits live while dragging so the shell updates
// immediately.
import QtQuick
import qs.common as KM

Column {
    id: root

    property string value: "#7cc7f5"
    property var presets: [
        { name: "Ocean", color: "#7cc7f5" },
        { name: "Sky", color: "#69b7ff" },
        { name: "Cyan", color: "#5ee1e6" },
        { name: "Mint", color: "#8bd5c2" },
        { name: "Emerald", color: "#7ddc9a" },
        { name: "Lime", color: "#b9dc6a" },
        { name: "Sand", color: "#e6c384" },
        { name: "Amber", color: "#f0a35e" },
        { name: "Coral", color: "#ef8f7a" },
        { name: "Rose", color: "#e78a8a" },
        { name: "Pink", color: "#e89ad0" },
        { name: "Lavender", color: "#c6a0e8" },
        { name: "Violet", color: "#a78bfa" },
        { name: "Indigo", color: "#8b9cf5" },
        { name: "Slate", color: "#9aa7b8" },
        { name: "Graphite", color: "#c3c9d2" }
    ]

    signal picked(string value)

    property real hsvHue: 200
    property real hsvSat: 0.5
    property real hsvVal: 0.96
    property bool internal: false

    spacing: 10

    function clamp01(v) {
        return Math.max(0, Math.min(1, v));
    }

    function hexToHsv(hex) {
        const m = /^#([0-9a-fA-F]{6})$/.exec(String(hex || "").trim());
        if (!m)
            return null;
        const c = Qt.darker("#" + m[1], 1.0);
        if (!c.valid)
            return null;
        return { h: c.hsvHue * 360, s: c.hsvSaturation, v: c.hsvValue };
    }

    function hsvToHex(h, s, v) {
        const c = Qt.hsva(root.clamp01(h / 360), root.clamp01(s),
            root.clamp01(v), 1);
        const to = x => ("0" + Math.round(x * 255).toString(16)).slice(-2);
        return "#" + to(c.r) + to(c.g) + to(c.b);
    }

    function currentHex() {
        return root.hsvToHex(root.hsvHue, root.hsvSat, root.hsvVal);
    }

    function syncFromValue() {
        const hsv = root.hexToHsv(root.value);
        if (!hsv)
            return;
        root.hsvHue = hsv.h;
        root.hsvSat = hsv.s;
        root.hsvVal = hsv.v;
    }

    function setHsv(h, s, v) {
        root.hsvHue = h;
        root.hsvSat = root.clamp01(s);
        root.hsvVal = root.clamp01(v);
        root.emitCurrent();
    }

    function emitCurrent() {
        const hex = root.currentHex();
        if (hexField && !hexField.activeFocus)
            hexField.text = hex;
        if (hex === root.value)
            return;
        root.internal = true;
        root.picked(hex);
        root.internal = false;
    }

    onValueChanged: {
        if (!root.internal)
            root.syncFromValue();
    }

    Component.onCompleted: root.syncFromValue()

    // Preset swatches. More options than a fixed theme list, and each one is
    // just an accent value so the picker stays the only source of truth.
    Flow {
        width: parent.width
        spacing: 7

        Repeater {
            model: root.presets

            Rectangle {
                id: swatch
                required property int index
                readonly property var preset: root.presets[index] || ({})

                width: 26
                height: 26
                radius: 13
                color: swatch.preset.color
                border {
                    width: String(swatch.preset.color).toLowerCase()
                        === String(root.value).toLowerCase() ? 2 : 1
                    color: String(swatch.preset.color).toLowerCase()
                        === String(root.value).toLowerCase()
                        ? KM.Palette.foreground : KM.Palette.pillBorder
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const hsv = root.hexToHsv(swatch.preset.color);
                        if (hsv)
                            root.setHsv(hsv.h, hsv.s, hsv.v);
                    }
                }
            }
        }
    }

    Row {
        width: parent.width
        spacing: 12

        // Saturation / value square.
        Item {
            id: svArea
            width: Math.max(120, parent.width - 182)
            height: 132

            Rectangle {
                anchors.fill: parent
                radius: 9
                color: Qt.hsva(root.hsvHue / 360, 1, 1, 1)
            }
            Rectangle {
                anchors.fill: parent
                radius: 9
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: "#ffffffff" }
                    GradientStop { position: 1.0; color: "#00ffffff" }
                }
            }
            Rectangle {
                anchors.fill: parent
                radius: 9
                gradient: Gradient {
                    orientation: Gradient.Vertical
                    GradientStop { position: 0.0; color: "#00000000" }
                    GradientStop { position: 1.0; color: "#ff000000" }
                }
            }

            Rectangle {
                x: root.hsvSat * svArea.width - 7
                y: (1 - root.hsvVal) * svArea.height - 7
                width: 14
                height: 14
                radius: 7
                color: "transparent"
                border {
                    width: 2
                    color: "#ffffff"
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.CrossCursor
                onPressed: mouse => pick(mouse.x, mouse.y)
                onPositionChanged: mouse => {
                    if (pressed)
                        pick(mouse.x, mouse.y);
                }

                function pick(px, py) {
                    root.hsvSat = root.clamp01(px / width);
                    root.hsvVal = root.clamp01(1 - py / height);
                    root.emitCurrent();
                }
            }
        }

        Column {
            width: 170
            spacing: 7

            Text {
                text: "ACCENT"
                color: KM.Palette.foreground
                opacity: 0.45
                font.pixelSize: 9
                font.weight: Font.DemiBold
            }

            Rectangle {
                width: parent.width
                height: 34
                radius: 8
                color: root.currentHex()
                border {
                    width: 1
                    color: KM.Palette.pillBorder
                }

                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 10
                        verticalCenter: parent.verticalCenter
                    }
                    text: root.currentHex().toUpperCase()
                    color: Qt.darker(root.currentHex(), 1.0).hsvValue > 0.62
                        ? "#10151c" : "#f5f7fa"
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                }
            }

            Rectangle {
                width: parent.width
                height: 32
                radius: 8
                color: KM.Palette.controlHover
                border {
                    width: 1
                    color: hexField.activeFocus
                        ? KM.Palette.accent : KM.Palette.pillBorder
                }

                TextInput {
                    id: hexField
                    anchors {
                        fill: parent
                        leftMargin: 9
                        rightMargin: 9
                    }
                    verticalAlignment: TextInput.AlignVCenter
                    color: KM.Palette.foreground
                    font.pixelSize: 11
                    selectByMouse: true
                    clip: true
                    text: root.currentHex()

                    onTextEdited: {
                        let v = text.trim().toLowerCase();
                        if (!v.startsWith("#"))
                            v = "#" + v;
                        if (!/^#[0-9a-f]{6}$/.test(v))
                            return;
                        const hsv = root.hexToHsv(v);
                        if (!hsv)
                            return;
                        root.hsvHue = hsv.h;
                        root.hsvSat = hsv.s;
                        root.hsvVal = hsv.v;
                        if (v !== root.value) {
                            root.internal = true;
                            root.picked(v);
                            root.internal = false;
                        }
                    }

                    onEditingFinished: text = root.currentHex()
                }
            }

            Text {
                width: parent.width
                text: "Drag the square or hue bar, click a preset, or type hex."
                color: KM.Palette.foreground
                opacity: 0.4
                font.pixelSize: 9
                wrapMode: Text.Wrap
            }
        }
    }

    // Hue bar.
    Item {
        id: hueArea
        width: parent.width
        height: 16

        Rectangle {
            anchors.fill: parent
            radius: 8
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: "#ff0000" }
                GradientStop { position: 0.1667; color: "#ffff00" }
                GradientStop { position: 0.3333; color: "#00ff00" }
                GradientStop { position: 0.5; color: "#00ffff" }
                GradientStop { position: 0.6667; color: "#0000ff" }
                GradientStop { position: 0.8333; color: "#ff00ff" }
                GradientStop { position: 1.0; color: "#ff0000" }
            }
        }

        Rectangle {
            x: Math.max(0, Math.min(hueArea.width - width,
                root.hsvHue / 360 * hueArea.width - width / 2))
            anchors.verticalCenter: parent.verticalCenter
            width: 7
            height: 18
            radius: 3
            color: "transparent"
            border {
                width: 2
                color: "#ffffff"
            }
        }

        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.CrossCursor
            onPressed: mouse => pick(mouse.x)
            onPositionChanged: mouse => {
                if (pressed)
                    pick(mouse.x);
            }

            function pick(px) {
                root.hsvHue = root.clamp01(px / width) * 360;
                root.emitCurrent();
            }
        }
    }
}
