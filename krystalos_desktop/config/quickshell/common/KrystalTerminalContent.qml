// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Terminal PTY, input forwarding and text surface shared by Krystal Terminal's
// layer-shell and KWin-managed windows. `window` is either base component.
import Quickshell
import Quickshell.Io
import QtQuick
import QtQml
import qs.common as KM

Item {
    id: content

    property var window: null
    readonly property alias terminalItem: surface
    readonly property alias surfaceItem: surface

    property bool announcedOutput: false

    // script(1) allocates a real PTY, so interactive shells and readline keep
    // working even though Quickshell's Process only exposes pipes. env(1)
    // resets the signals script leaves ignored; without it, ^C is echoed by
    // the PTY but its SIGINT is inherited as ignored by the shell's children.
    readonly property var terminalCommand: [
        "/usr/bin/script",
        "-qec",
        "exec env --default-signal=INT --default-signal=QUIT "
        + "--default-signal=TERM /bin/bash --noprofile --norc",
        "/dev/null"
    ]

    // Turn PTY bytes into something a plain QML Text can draw. Escape sequences
    // are removed, backspace edits are applied, carriage returns truncate the
    // current line, and tabs become spaces. The result is capped so a long
    // session cannot grow an unlimited Text node.
    function cleanOutput(value) {
        let raw = String(value || "");
        raw = raw.replace(/\u001b\][^\u0007\u001b]*(?:\u0007|\u001b\\)/g, "");
        raw = raw.replace(/\u001b\[[0-?]*[ -/]*[@-~]/g, "");
        raw = raw.replace(/\u001b[@-Z\\-_]/g, "");
        raw = raw.replace(/\u000d(?=\n)/g, "");

        let out = "";
        for (const ch of raw) {
            if (ch === "\u0008") {
                out = out.slice(0, -1);
            } else if (ch === "\u000d") {
                out = out.slice(0, out.lastIndexOf("\n") + 1);
            } else if (ch === "\t") {
                out += "    ";
            } else if (ch === "\n" || ch >= " ") {
                out += ch;
            }
        }
        return out.slice(-40000);
    }

    // Forward keys straight to the PTY and let the shell's own line editor do
    // echo and editing. The visible output is the PTY stream plus a block caret.
    function sendKey(event) {
        if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            shell.write("\r");
        } else if (event.key === Qt.Key_Backspace) {
            shell.write("\u007f");
        } else if (event.key === Qt.Key_Tab) {
            shell.write("\t");
        } else if (event.key === Qt.Key_Up) {
            shell.write("\u001b[A");
        } else if (event.key === Qt.Key_Down) {
            shell.write("\u001b[B");
        } else if (event.key === Qt.Key_Right) {
            shell.write("\u001b[C");
        } else if (event.key === Qt.Key_Left) {
            shell.write("\u001b[D");
        } else if (event.key === Qt.Key_Home) {
            shell.write("\u001b[H");
        } else if (event.key === Qt.Key_End) {
            shell.write("\u001b[F");
        } else if (event.key === Qt.Key_Delete) {
            shell.write("\u001b[3~");
        } else if (event.key === Qt.Key_PageUp) {
            shell.write("\u001b[5~");
        } else if (event.key === Qt.Key_PageDown) {
            shell.write("\u001b[6~");
        } else if ((event.modifiers & Qt.ControlModifier)
            && event.key >= Qt.Key_A && event.key <= Qt.Key_Z) {
            // Ctrl+A .. Ctrl+Z map to control bytes 0x01 .. 0x1a, which covers
            // Ctrl+C, Ctrl+D, Ctrl+L, Ctrl+R and Ctrl+Z without special cases.
            shell.write(String.fromCharCode(event.key - Qt.Key_A + 1));
        } else {
            const text = String(event.text || "");
            if (!text || (event.modifiers & (Qt.AltModifier | Qt.MetaModifier))) return false;
            shell.write(text);
        }
        return true;
    }

    Component.onCompleted: {
        console.log("[KrystalOS] Krystal Terminal created");
        shell.running = true;
        keySink.forceActiveFocus();
    }

    Component.onDestruction: shell.running = false

    Connections {
        target: window
        function onIsClosedChanged() {
            if (window.isClosed) {
                shell.running = false;
                console.log("[KrystalOS] Krystal Terminal closed");
                return;
            }
            // Restart the PTY when Start restores a window that was closed.
            if (!shell.running) shell.running = true;
            if (keySink) keySink.forceActiveFocus();
        }
    }

    Process {
        id: shell
        command: content.terminalCommand
        workingDirectory: String(Quickshell.env("HOME") || "/")
        environment: {
            "TERM": "xterm-256color",
            "COLORTERM": "truecolor"
        }
        stdinEnabled: true

        stdout: StdioCollector {
            id: outputCollector
            // StdioCollector buffers until stream end by default, which would
            // hide a long-lived shell's output entirely.
            waitForEnd: false

            // Confirm the PTY is really producing bytes without dumping shell
            // output into the session log.
            onDataChanged: {
                if (!text) return;
                if (!content.announcedOutput) {
                    content.announcedOutput = true;
                    console.log("[KrystalOS] Krystal Terminal shell output ready");
                }
                Qt.callLater(function() { outputFlick.scrollToBottom(); });
            }
        }
        stderr: StdioCollector {
            id: errorCollector
            waitForEnd: false
        }
    }

    Item {
        id: surface
        anchors.fill: parent
        transformOrigin: Item.Center
        scale: window.windowScale
        opacity: window.windowOpacity

        // Exposed so the Normal Mode blur region follows the same rounding as
        // the visible frame: 12 px normally, square when maximized.
        property int radius: window.nativeDecorations ? 0
            : (window.maximized ? 0 : KM.Metrics.radius)

        Rectangle {
            id: frame
            anchors.fill: parent
            radius: surface.radius
            color: KM.Palette.glass ? KM.Palette.glassTint : KM.Palette.surface
            border {
                width: 1
                color: KM.Palette.border
            }
        }

        KM.KrystalIcon {
            id: titleIcon
            visible: !window.nativeDecorations
            anchors {
                left: parent.left
                leftMargin: KM.Metrics.spaceMd
                verticalCenter: titleStrip.verticalCenter
            }
            name: "terminal"
            size: 26
        }

        Text {
            id: title
            visible: !window.nativeDecorations
            anchors {
                left: titleIcon.right
                leftMargin: KM.Metrics.spaceSm
                verticalCenter: titleStrip.verticalCenter
            }
            text: "Krystal Terminal"
            color: KM.Palette.foreground
            font {
                pixelSize: 13
                bold: true
            }
        }

        Item {
            id: titleStrip
            anchors {
                left: parent.left
                right: parent.right
                top: parent.top
            }
            height: KM.Metrics.barHeight
        }

        WindowControls {
            visible: !window.nativeDecorations
            anchors {
                right: parent.right
                rightMargin: KM.Metrics.spaceSm
                verticalCenter: titleStrip.verticalCenter
            }
            maximized: window.maximized
            foreground: KM.Palette.foreground

            onCloseRequested: window.requestClose()
            onMinimizeRequested: {
                window.toggleMinimize();
                if (!window.collapsed) keySink.forceActiveFocus();
            }
            onMaximizeRequested: {
                window.toggleMaximize();
                keySink.forceActiveFocus();
            }
        }

        // PTY output, including the shell's own echo, scrolls as one text
        // surface. A transparent MouseArea over it focuses the window on
        // click without stealing keys from the focus sink below.
        Item {
            id: body
            anchors {
                fill: parent
                topMargin: window.nativeDecorations
                    ? KM.Metrics.spaceMd : KM.Metrics.barHeight
                bottomMargin: KM.Metrics.spaceMd
                leftMargin: KM.Metrics.spaceMd
                rightMargin: KM.Metrics.spaceMd
            }
            visible: !window.collapsed

            Flickable {
                id: outputFlick
                anchors.fill: parent
                clip: true
                interactive: true
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: Math.max(height, outputText.implicitHeight)

                function scrollToBottom() {
                    outputFlick.contentY = Math.max(
                        0, outputFlick.contentHeight - outputFlick.height
                    );
                }

                Text {
                    id: outputText
                    width: outputFlick.width
                    text: content.cleanOutput(outputCollector.text
                        + errorCollector.text) + "█"
                    color: KM.Palette.foreground
                    opacity: 0.92
                    font {
                        family: "monospace"
                        pixelSize: 13
                    }
                    wrapMode: Text.WrapAnywhere
                    renderType: Text.NativeRendering
                }
            }

            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton
                z: 1
                // Focus on press without swallowing the drag underneath.
                onPressed: mouse => {
                    if (window.requestActivate) window.requestActivate();
                    keySink.forceActiveFocus();
                    mouse.accepted = false;
                }
            }
        }

        // An invisible focus item owns the keyboard.
        Item {
            id: keySink
            anchors.fill: body
            visible: !window.collapsed
            focus: true
            Keys.enabled: true
            onActiveFocusChanged: console.log(
                "[KrystalOS] Krystal Terminal input focus=" + activeFocus
            )
            Keys.onPressed: event => {
                if (content.sendKey(event)) event.accepted = true;
            }
        }

        Text {
            anchors {
                left: parent.left
                leftMargin: KM.Metrics.spaceMd
                verticalCenter: titleStrip.verticalCenter
            }
            visible: window.collapsed && !window.nativeDecorations
            text: "Krystal Terminal — running"
            color: KM.Palette.foreground
            opacity: 0.8
            font.pixelSize: 13
        }
    }
}
