// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Calculator state and UI shared by Krystal Calculator's layer-shell (Light Mode)
// and KWin-managed (Normal Mode) windows. `window` is either base component.
import QtQuick
import QtQml
import qs.common as KM

Item {
    id: content

    property var window: null
    readonly property alias calculatorItem: surface
    readonly property alias surfaceItem: surface

    property string displayValue: "0"
    property string expressionText: ""
    property string pendingOperator: ""
    property bool waitingForOperand: true
    property real accumulator: 0
    property string lastOperator: ""
    property real lastOperand: 0
    property bool hasError: false

    // One-shot 9 + 10 joke. Phases: 0 armed, 1 showed 21, 2 showed the insult,
    // 3 locked on the correct answer, 4 finished/cancelled for this window.
    // A new window (or a closed window reopened) starts back at phase 0.
    property int easterEggPhase: 0
    property real easterEggCorrectResult: 0
    property string easterEggOperator: ""
    property real easterEggOperand: 0

    readonly property var buttons: [
        { label: "AC", kind: "clear", style: "special" },
        { label: "±", kind: "sign", style: "special" },
        { label: "%", kind: "percent", style: "special" },
        { label: "÷", kind: "operator", value: "/", style: "operator" },
        { label: "7", kind: "digit", value: "7", style: "digit" },
        { label: "8", kind: "digit", value: "8", style: "digit" },
        { label: "9", kind: "digit", value: "9", style: "digit" },
        { label: "×", kind: "operator", value: "*", style: "operator" },
        { label: "4", kind: "digit", value: "4", style: "digit" },
        { label: "5", kind: "digit", value: "5", style: "digit" },
        { label: "6", kind: "digit", value: "6", style: "digit" },
        { label: "−", kind: "operator", value: "-", style: "operator" },
        { label: "1", kind: "digit", value: "1", style: "digit" },
        { label: "2", kind: "digit", value: "2", style: "digit" },
        { label: "3", kind: "digit", value: "3", style: "digit" },
        { label: "+", kind: "operator", value: "+", style: "operator" },
        { label: "⌫", kind: "backspace", style: "special" },
        { label: "0", kind: "digit", value: "0", style: "digit" },
        { label: ".", kind: "decimal", style: "digit" },
        { label: "=", kind: "equals", style: "equals" }
    ]

    function operatorSymbol(op) {
        if (op === "/") return "÷";
        if (op === "*") return "×";
        if (op === "-") return "−";
        return "+";
    }

    // Avoid exposing binary float noise such as 0.30000000000000004. Values
    // outside this range switch to scientific notation so the display never
    // overflows the glass panel.
    function formatNumber(value) {
        if (typeof value !== "number" || !isFinite(value)) return "Error";
        if (value === 0) return "0";

        const rounded = Number(value.toPrecision(12));
        if (Math.abs(rounded) >= 1e12 || Math.abs(rounded) < 1e-9) {
            return rounded.toExponential(6).replace(/\.?0+e/, "e");
        }
        const text = String(rounded);
        return text.length > 16
            ? rounded.toExponential(6).replace(/\.?0+e/, "e")
            : text;
    }

    function applyOperator(a, b, op) {
        if (op === "/" && b === 0) return NaN;
        if (op === "+") return Number((a + b).toPrecision(12));
        if (op === "-") return Number((a - b).toPrecision(12));
        if (op === "*") return Number((a * b).toPrecision(12));
        if (op === "/") return Number((a / b).toPrecision(12));
        return b;
    }

    function clearAll() {
        content.finishEasterEggSequence();
        content.displayValue = "0";
        content.expressionText = "";
        content.pendingOperator = "";
        content.accumulator = 0;
        content.waitingForOperand = true;
        content.lastOperator = "";
        content.lastOperand = 0;
        content.hasError = false;
        keySink.forceActiveFocus();
    }

    function clearEntry() {
        if (content.hasError) {
            content.clearAll();
            return;
        }
        content.displayValue = "0";
        content.waitingForOperand = true;
        keySink.forceActiveFocus();
    }

    function showError() {
        content.displayValue = "Error";
        content.expressionText = "";
        content.pendingOperator = "";
        content.accumulator = 0;
        content.waitingForOperand = true;
        content.lastOperator = "";
        content.lastOperand = 0;
        content.hasError = true;
        content.finishEasterEggSequence();
    }

    // Any new entry cancels the scripted equals-press sequence. The phase moves
    // to 4 rather than 0 so the joke cannot fire again until the window reopens.
    function finishEasterEggSequence() {
        if (content.easterEggPhase > 0 && content.easterEggPhase < 4)
            content.easterEggPhase = 4;
    }

    function resetForNewSession() {
        content.clearAll();
        content.easterEggPhase = 0;
        content.easterEggCorrectResult = 0;
        content.easterEggOperator = "";
        content.easterEggOperand = 0;
    }

    function setResult(value) {
        if (typeof value !== "number" || !isFinite(value)) {
            content.showError();
            return false;
        }
        content.displayValue = content.formatNumber(value);
        return true;
    }

    function digitPressed(digit) {
        content.finishEasterEggSequence();
        if (content.hasError) content.clearAll();
        if (content.waitingForOperand || content.displayValue === "0"
            || content.displayValue === "Error") {
            content.displayValue = digit;
        } else if (content.displayValue === "-0") {
            content.displayValue = "-" + digit;
        } else if (content.displayValue.length < 16) {
            content.displayValue += digit;
        }
        content.waitingForOperand = false;
        keySink.forceActiveFocus();
    }

    function decimalPressed() {
        content.finishEasterEggSequence();
        if (content.hasError) content.clearAll();
        if (content.waitingForOperand) {
            content.displayValue = "0.";
        } else if (content.displayValue === "-0") {
            content.displayValue = "-0.";
        } else if (!content.displayValue.includes(".")) {
            content.displayValue += ".";
        }
        content.waitingForOperand = false;
        keySink.forceActiveFocus();
    }

    function toggleSign() {
        content.finishEasterEggSequence();
        if (content.hasError) return;
        if (content.displayValue === "0") {
            content.displayValue = "-0";
        } else if (content.displayValue.startsWith("-")) {
            content.displayValue = content.displayValue.slice(1);
        } else {
            content.displayValue = "-" + content.displayValue;
        }
        content.waitingForOperand = false;
        keySink.forceActiveFocus();
    }

    function percentPressed() {
        content.finishEasterEggSequence();
        if (content.hasError) return;
        content.displayValue = content.formatNumber(Number(content.displayValue) / 100);
        content.waitingForOperand = false;
        keySink.forceActiveFocus();
    }

    function backspace() {
        content.finishEasterEggSequence();
        if (content.hasError) {
            content.clearAll();
            return;
        }
        if (content.waitingForOperand) return;
        if (content.displayValue.length <= 1
            || (content.displayValue.length === 2
                && content.displayValue.startsWith("-"))) {
            content.displayValue = "0";
            content.waitingForOperand = true;
        } else {
            content.displayValue = content.displayValue.slice(0, -1);
        }
        keySink.forceActiveFocus();
    }

    function chooseOperator(op) {
        content.finishEasterEggSequence();
        if (content.hasError) content.clearAll();

        const current = Number(content.displayValue);
        if (content.pendingOperator && !content.waitingForOperand) {
            const result = content.applyOperator(
                content.accumulator, current, content.pendingOperator
            );
            if (!content.setResult(result)) return;
            content.expressionText = content.formatNumber(content.accumulator)
                + " " + content.operatorSymbol(content.pendingOperator)
                + " " + content.formatNumber(current) + " =";
            content.accumulator = Number(content.displayValue);
        } else {
            content.accumulator = current;
            content.expressionText = content.formatNumber(current)
                + " " + content.operatorSymbol(op);
        }

        content.pendingOperator = op;
        content.waitingForOperand = true;
        content.lastOperator = "";
        content.lastOperand = 0;
        keySink.forceActiveFocus();
    }

    function equals() {
        if (content.hasError) return;

        let op = content.pendingOperator;
        let base = content.accumulator;
        let operand = content.waitingForOperand
            ? content.accumulator : Number(content.displayValue);

        if (!op) {
            op = content.lastOperator;
            base = Number(content.displayValue);
            operand = content.lastOperand;
        }
        if (!op) return;

        // First equals on an explicit 9 + 10 gets the joke answer.
        if (content.easterEggPhase === 0
            && content.pendingOperator === "+"
            && !content.waitingForOperand
            && content.expressionText === "9 +"
            && content.accumulator === 9
            && operand === 10) {
            content.easterEggCorrectResult = content.applyOperator(9, 10, "+");
            content.easterEggOperator = op;
            content.easterEggOperand = operand;
            content.easterEggPhase = 1;
            content.expressionText = "9 + 10 =";
            content.displayValue = "21";
            content.lastOperator = op;
            content.lastOperand = operand;
            content.accumulator = Number(content.displayValue);
            content.pendingOperator = "";
            content.waitingForOperand = true;
            keySink.forceActiveFocus();
            return;
        }

        // Second equals delivers the punchline.
        if (content.easterEggPhase === 1) {
            content.easterEggPhase = 2;
            content.expressionText = "9 + 10 =";
            content.displayValue = "You stupid";
            content.lastOperator = content.easterEggOperator;
            content.lastOperand = content.easterEggOperand;
            content.accumulator = content.easterEggCorrectResult;
            content.pendingOperator = "";
            content.waitingForOperand = true;
            keySink.forceActiveFocus();
            return;
        }

        // Third and later equals stay on the real answer for this window.
        if (content.easterEggPhase === 2 || content.easterEggPhase === 3) {
            content.easterEggPhase = 3;
            content.expressionText = "9 + 10 =";
            if (!content.setResult(content.easterEggCorrectResult)) return;
            content.lastOperator = content.easterEggOperator;
            content.lastOperand = content.easterEggOperand;
            content.accumulator = content.easterEggCorrectResult;
            content.pendingOperator = "";
            content.waitingForOperand = true;
            keySink.forceActiveFocus();
            return;
        }

        const result = content.applyOperator(base, operand, op);
        content.expressionText = content.formatNumber(base)
            + " " + content.operatorSymbol(op)
            + " " + content.formatNumber(operand) + " =";
        if (!content.setResult(result)) return;

        content.lastOperator = op;
        content.lastOperand = operand;
        content.pendingOperator = "";
        content.accumulator = Number(content.displayValue);
        content.waitingForOperand = true;
        keySink.forceActiveFocus();
    }

    function pressButton(button) {
        switch (button.kind) {
        case "digit":
            content.digitPressed(button.value);
            break;
        case "decimal":
            content.decimalPressed();
            break;
        case "operator":
            content.chooseOperator(button.value);
            break;
        case "equals":
            content.equals();
            break;
        case "clear":
            content.clearAll();
            break;
        case "backspace":
            content.backspace();
            break;
        case "sign":
            content.toggleSign();
            break;
        case "percent":
            content.percentPressed();
            break;
        }
    }

    function handleKey(event) {
        if (event.modifiers & (Qt.ControlModifier | Qt.AltModifier
            | Qt.MetaModifier)) return false;

        const key = event.key;
        const text = String(event.text || "");
        if (key >= Qt.Key_0 && key <= Qt.Key_9) {
            content.digitPressed(String(key - Qt.Key_0));
            return true;
        }
        if (key >= Qt.Key_Numpad0 && key <= Qt.Key_Numpad9) {
            content.digitPressed(String(key - Qt.Key_Numpad0));
            return true;
        }

        switch (key) {
        case Qt.Key_Plus:
        case Qt.Key_NumpadPlus:
            content.chooseOperator("+");
            return true;
        case Qt.Key_Minus:
        case Qt.Key_NumpadMinus:
            content.chooseOperator("-");
            return true;
        case Qt.Key_Asterisk:
        case Qt.Key_NumpadMultiply:
            content.chooseOperator("*");
            return true;
        case Qt.Key_Slash:
        case Qt.Key_NumpadDivide:
            content.chooseOperator("/");
            return true;
        case Qt.Key_Period:
        case Qt.Key_Comma:
        case Qt.Key_NumpadDecimal:
            content.decimalPressed();
            return true;
        case Qt.Key_Return:
        case Qt.Key_Enter:
        case Qt.Key_Equal:
            content.equals();
            return true;
        case Qt.Key_Backspace:
            content.backspace();
            return true;
        case Qt.Key_Delete:
            content.clearEntry();
            return true;
        case Qt.Key_Escape:
            content.clearAll();
            return true;
        case Qt.Key_Percent:
            content.percentPressed();
            return true;
        case Qt.Key_C:
            content.clearAll();
            return true;
        }

        if (text === "+") { content.chooseOperator("+"); return true; }
        if (text === "-") { content.chooseOperator("-"); return true; }
        if (text === "*") { content.chooseOperator("*"); return true; }
        if (text === "/") { content.chooseOperator("/"); return true; }
        if (text === "%") { content.percentPressed(); return true; }
        return false;
    }

    Component.onCompleted: {
        console.log("[KrystalOS] Krystal Calculator created");
        keySink.forceActiveFocus();
    }

    Connections {
        target: window
        function onIsClosedChanged() {
            if (window.isClosed) {
                console.log("[KrystalOS] Krystal Calculator closed");
            } else {
                // Reopened windows get a fresh calculator and a fresh joke.
                content.resetForNewSession();
            }
        }
        function onVisibleChanged() {
            if (window.visible && !window.isClosed)
                content.resetForNewSession();
        }
    }

    Item {
        id: surface
        anchors.fill: parent
        transformOrigin: Item.Center
        scale: window.windowScale
        opacity: window.windowOpacity

        // Native decorations supply the rounded frame in Normal Mode; the
        // KWin effect only rounds the lower corners of the client surface.
        property int radius: window.nativeDecorations ? 0
            : (window.maximized ? 0 : KM.Metrics.radius)

        Rectangle {
            anchors.fill: parent
            radius: surface.radius
            color: KM.Palette.glass ? KM.Palette.glassTint : KM.Palette.surface
            border {
                width: 1
                color: KM.Palette.border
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

        KM.KrystalIcon {
            id: titleIcon
            visible: !window.nativeDecorations
            anchors {
                left: parent.left
                leftMargin: KM.Metrics.spaceMd
                verticalCenter: titleStrip.verticalCenter
            }
            name: "calculator"
            size: 26
        }

        Text {
            visible: !window.nativeDecorations
            anchors {
                left: titleIcon.right
                leftMargin: KM.Metrics.spaceSm
                verticalCenter: titleStrip.verticalCenter
            }
            text: "Krystal Calculator"
            color: KM.Palette.foreground
            font {
                pixelSize: 13
                bold: true
            }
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
                keySink.forceActiveFocus();
            }
            onMaximizeRequested: {
                window.toggleMaximize();
                keySink.forceActiveFocus();
            }
        }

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

            // The invisible focus item sits below the buttons so pointer input
            // still reaches them, while keyboard input keeps a stable owner.
            Item {
                id: keySink
                anchors.fill: parent
                focus: true
                Keys.enabled: true
                Keys.onPressed: event => {
                    if (content.handleKey(event)) event.accepted = true;
                }
            }

            Column {
                anchors.fill: parent
                spacing: KM.Metrics.spaceSm

                Rectangle {
                    id: displayPanel
                    width: parent.width
                    height: 84
                    radius: KM.Metrics.radius
                    color: KM.Palette.glass
                        ? KM.Palette.pillTint : KM.Palette.surface
                    border {
                        width: 1
                        color: KM.Palette.pillBorder
                    }

                    Text {
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: KM.Metrics.spaceSm
                        }
                        text: content.expressionText || "Krystal Calculator"
                        color: KM.Palette.foreground
                        opacity: content.expressionText ? 0.72 : 0.45
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideLeft
                        font.pixelSize: 11
                    }

                    Text {
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                            margins: KM.Metrics.spaceSm
                        }
                        text: content.displayValue
                        color: content.hasError
                            ? KM.Palette.dangerHover : KM.Palette.foreground
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideLeft
                        font {
                            pixelSize: content.displayValue.length > 10 ? 22 : 30
                            bold: true
                        }
                    }
                }

                Grid {
                    id: buttonGrid
                    width: parent.width
                    height: parent.height - displayPanel.height
                        - KM.Metrics.spaceSm
                    columns: 4
                    rows: 5
                    spacing: KM.Metrics.spaceSm

                    Repeater {
                        model: content.buttons

                        Rectangle {
                            property bool operatorButton:
                                modelData.style === "operator"
                                || modelData.style === "equals"
                            property bool activeOperator:
                                modelData.style === "operator"
                                && content.pendingOperator === modelData.value
                                && content.waitingForOperand

                            width: (buttonGrid.width - buttonGrid.spacing * 3) / 4
                            height: (buttonGrid.height - buttonGrid.spacing * 4) / 5
                            radius: 8
                            color: operatorButton
                                ? (buttonMouse.containsMouse || activeOperator
                                    ? Qt.lighter(KM.Palette.accent, 1.12)
                                    : KM.Palette.accent)
                                : (buttonMouse.containsMouse
                                    ? KM.Palette.controlHover
                                    : KM.Palette.pillTint)
                            border {
                                width: 1
                                color: KM.Palette.pillBorder
                            }

                            Text {
                                anchors.centerIn: parent
                                text: modelData.label
                                color: operatorButton
                                    ? KM.Palette.surface : KM.Palette.foreground
                                font {
                                    pixelSize: parent.height > 52 ? 18 : 15
                                    bold: operatorButton
                                }
                            }

                            MouseArea {
                                id: buttonMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: content.pressButton(modelData)
                            }
                        }
                    }
                }
            }
        }

        Text {
            anchors {
                left: parent.left
                leftMargin: KM.Metrics.spaceMd
                verticalCenter: titleStrip.verticalCenter
            }
            visible: window.collapsed && !window.nativeDecorations
            text: "Krystal Calculator — ready"
            color: KM.Palette.foreground
            opacity: 0.8
            font.pixelSize: 13
        }
    }
}
