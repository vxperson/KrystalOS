// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Krystal Viewer's shared surface. One component covers text editing, image
// preview and audio/video playback; both window bases use it unchanged.
import Quickshell.Io
import QtQuick
import QtMultimedia
import qs.common as KM

Item {
    id: content

    property var window: null
    property string filePath: ""
    property string kind: "text"

    property bool dirty: false
    property bool loadingText: true
    property real imageZoom: 1
    property string errorText: ""
    property string noticeText: ""
    property string convertedImage: ""
    property string conversionPath: ""

    property string imageTool: "view"
    property color brushColor: "#f2f2f2"
    property int brushSize: 8
    property var strokes: []
    property int strokeCount: 0
    property bool exportingImage: false
    property bool editImageReady: false
    property int imageWidth: 0
    property int imageHeight: 0

    // Crop rectangles are normalized to the original source image. Pending
    // rectangles are relative to the current (already cropped) view, so crops
    // can be applied repeatedly without losing earlier stroke coordinates.
    property var cropRect: ({ x: 0, y: 0, w: 1, h: 1 })
    property var pendingCrop: ({ x: 0, y: 0, w: 0, h: 0 })

    readonly property alias viewerItem: surface
    readonly property alias surfaceItem: surface
    readonly property alias editor: textEditor
    readonly property alias mediaPlayer: player

    function baseName(path) {
        const trimmed = String(path || "").replace(/\/+$/, "");
        return trimmed.split("/").pop() || trimmed || "Untitled";
    }

    function fileUrl(path) {
        const value = String(path || "");
        if (!value) return "";
        if (value.startsWith("file://")) return value;
        return Qt.resolvedUrl(value);
    }

    function directImageExt() {
        const ext = KM.Viewer.extension(content.filePath);
        return [
            "png", "jpg", "jpeg", "jfif", "gif", "svg", "svgz", "bmp",
            "ico", "cur", "pbm", "pgm", "ppm", "xbm", "xpm"
        ].indexOf(ext) >= 0;
    }

    function imageSource() {
        if (content.convertedImage) return content.convertedImage;
        return content.directImageExt() ? content.fileUrl(content.filePath) : "";
    }

    // Qt's image plugins are small on the ISO. Fall back to ffmpeg for formats
    // it cannot decode directly (WebP, AVIF, HEIC, and any missing plugin).
    function convertImage() {
        if (content.kind !== "image" || content.conversionPath) return;
        const stamp = Date.now() + "-" + Math.floor(Math.random() * 1000000);
        content.conversionPath = "/tmp/krystalos-viewer-" + stamp + ".png";
        content.errorText = "";
        imageConverter.exec([
            "/usr/bin/ffmpeg", "-loglevel", "error", "-y",
            "-i", content.filePath, "-frames:v", "1", content.conversionPath
        ]);
    }

    function formatTime(ms) {
        const seconds = Math.max(0, Math.floor(Number(ms || 0) / 1000));
        const minutes = Math.floor(seconds / 60);
        const rest = seconds % 60;
        return minutes + ":" + (rest < 10 ? "0" : "") + rest;
    }

    function save() {
        if (content.kind === "image") {
            content.saveImage();
            return;
        }
        if (content.kind !== "text") return;
        content.errorText = "";
        content.noticeText = "Saving…";
        textFile.setText(textEditor.text);
    }

    function editedPath() {
        const trimmed = String(content.filePath || "");
        const slash = trimmed.lastIndexOf("/");
        const dir = slash >= 0 ? trimmed.slice(0, slash + 1) : "";
        const name = slash >= 0 ? trimmed.slice(slash + 1) : trimmed;
        const dot = name.lastIndexOf(".");
        const stem = dot > 0 ? name.slice(0, dot) : name;
        return dir + stem + "-edited.png";
    }

    function isFullCrop() {
        return content.cropRect.x === 0 && content.cropRect.y === 0
            && content.cropRect.w === 1 && content.cropRect.h === 1;
    }

    function croppedSize() {
        return Qt.size(
            Math.max(1, Math.round(content.imageWidth * content.cropRect.w)),
            Math.max(1, Math.round(content.imageHeight * content.cropRect.h))
        );
    }

    function cropPixels(width, height) {
        const selection = content.pendingCrop;
        return Qt.rect(
            selection.x * width, selection.y * height,
            Math.max(1, selection.w * width),
            Math.max(1, selection.h * height)
        );
    }

    function updatePendingCrop(x1, y1, x2, y2, width, height) {
        const left = Math.max(0, Math.min(width, Math.min(x1, x2))) / width;
        const top = Math.max(0, Math.min(height, Math.min(y1, y2))) / height;
        const right = Math.max(0, Math.min(width, Math.max(x1, x2))) / width;
        const bottom = Math.max(0, Math.min(height, Math.max(y1, y2))) / height;
        content.pendingCrop = {
            x: left,
            y: top,
            w: Math.max(0.02, right - left),
            h: Math.max(0.02, bottom - top)
        };
    }

    function applyCrop() {
        const selection = content.pendingCrop;
        if (selection.w <= 0 || selection.h <= 0) return;
        content.cropRect = {
            x: content.cropRect.x + selection.x * content.cropRect.w,
            y: content.cropRect.y + selection.y * content.cropRect.h,
            w: selection.w * content.cropRect.w,
            h: selection.h * content.cropRect.h
        };
        content.pendingCrop = { x: 0, y: 0, w: 0, h: 0 };
        content.imageTool = "view";
        content.dirty = true;
        annotation.requestPaint();
        keySink.forceActiveFocus();
    }

    function resetCrop() {
        content.cropRect = { x: 0, y: 0, w: 1, h: 1 };
        content.pendingCrop = { x: 0, y: 0, w: 0, h: 0 };
        content.imageTool = "view";
        content.dirty = true;
        annotation.requestPaint();
        keySink.forceActiveFocus();
    }

    function cancelCrop() {
        content.pendingCrop = { x: 0, y: 0, w: 0, h: 0 };
        content.imageTool = "view";
        annotation.requestPaint();
        keySink.forceActiveFocus();
    }

    function setTool(tool) {
        content.imageTool = tool;
        if (tool !== "view") annotation.requestPaint();
        keySink.forceActiveFocus();
    }

    function loadEditImage() {
        const source = content.imageSource();
        if (!source) return;
        if (annotation.isImageLoaded(source)) {
            content.editImageReady = true;
            annotation.requestPaint();
            return;
        }
        if (annotation.isImageLoading(source)) return;
        content.editImageReady = false;
        annotation.loadImage(source);
    }

    function sourcePoint(x, y) {
        return [
            content.cropRect.x + (x / Math.max(1, annotation.width))
                * content.cropRect.w,
            content.cropRect.y + (y / Math.max(1, annotation.height))
                * content.cropRect.h
        ];
    }

    function beginStroke(x, y) {
        if (content.imageTool === "view" || content.imageTool === "crop"
            || !annotation.width) return;
        content.strokes.push({
            tool: content.imageTool,
            color: content.brushColor,
            size: content.brushSize,
            points: [content.sourcePoint(x, y)]
        });
        content.strokeCount = content.strokes.length;
        content.dirty = true;
        annotation.requestPaint();
    }

    function extendStroke(x, y) {
        const stroke = content.strokes[content.strokes.length - 1];
        if (!stroke) return;
        stroke.points.push(content.sourcePoint(x, y));
        annotation.requestPaint();
    }

    function undoStroke() {
        if (!content.strokes.length) return;
        content.strokes.pop();
        content.strokeCount = content.strokes.length;
        content.dirty = content.strokes.length > 0;
        annotation.requestPaint();
    }

    function clearStrokes() {
        content.strokes = [];
        content.strokeCount = 0;
        content.dirty = false;
        annotation.requestPaint();
    }

    function displayedImageSize() {
        const cropped = content.croppedSize();
        const iw = Math.max(1, cropped.width);
        const ih = Math.max(1, cropped.height);
        const viewportRatio = preview.width / Math.max(1, preview.height);
        const imageRatio = iw / ih;
        return imageRatio > viewportRatio
            ? Qt.size(preview.width, preview.width / imageRatio)
            : Qt.size(preview.height * imageRatio, preview.height);
    }

    function paintStrokes(ctx, width, height, scale) {
        for (let i = 0; i < content.strokes.length; i++) {
            const stroke = content.strokes[i];
            const widthScale = stroke.tool === "marker" ? 3
                : (stroke.tool === "eraser" ? 2 : 1);
            const lineWidth = Math.max(1, stroke.size * scale * widthScale);
            ctx.save();
            ctx.globalCompositeOperation = stroke.tool === "eraser"
                ? "destination-out" : "source-over";
            ctx.globalAlpha = stroke.tool === "marker" ? 0.35 : 1;
            ctx.strokeStyle = stroke.color;
            ctx.fillStyle = stroke.color;
            ctx.lineWidth = lineWidth;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";
            ctx.beginPath();
            for (let j = 0; j < stroke.points.length; j++) {
                const px = (stroke.points[j][0] - content.cropRect.x)
                    * width / content.cropRect.w;
                const py = (stroke.points[j][1] - content.cropRect.y)
                    * height / content.cropRect.h;
                if (j === 0) ctx.moveTo(px, py);
                else ctx.lineTo(px, py);
            }
            if (stroke.points.length === 1) {
                const point = stroke.points[0];
                ctx.arc(
                    (point[0] - content.cropRect.x) * width / content.cropRect.w,
                    (point[1] - content.cropRect.y) * height / content.cropRect.h,
                    lineWidth / 2, 0, Math.PI * 2
                );
                ctx.fill();
            } else {
                ctx.stroke();
            }
            ctx.restore();
        }
    }

    function saveImage() {
        if (content.kind !== "image" || !content.imageWidth
            || !content.imageHeight || content.exportingImage) return;
        content.exportingImage = true;
        content.errorText = "";
        content.noticeText = "Saving…";
        exportCanvas.loadImage(content.imageSource());
        exportCanvas.requestPaint();
    }

    function zoomBy(delta) {
        if (content.kind !== "image") return;
        content.imageZoom = Math.max(0.25, Math.min(8, content.imageZoom + delta));
    }

    function togglePlayback() {
        if (content.kind !== "video" && content.kind !== "audio") return;
        if (player.playbackState === MediaPlayer.PlayingState) player.pause();
        else player.play();
    }

    function seekBy(delta) {
        if (!player.seekable || player.duration <= 0) return;
        const next = Math.max(0, Math.min(player.duration, player.position + delta));
        player.seek(next);
    }

    function seekRatio(ratio) {
        if (!player.seekable || player.duration <= 0) return;
        const value = Math.max(0, Math.min(1, ratio));
        player.seek(Math.round(player.duration * value));
    }

    FileView {
        id: textFile
        path: content.kind === "text" ? content.filePath : ""
        atomicWrites: true

        onLoaded: {
            textEditor.text = textFile.text();
            content.loadingText = false;
            content.dirty = false;
            content.errorText = "";
        }
        onLoadFailed: {
            content.loadingText = false;
            content.errorText = "Could not open this text file";
        }
        onSaved: {
            content.dirty = false;
            content.noticeText = "Saved " + content.baseName(content.filePath);
            noticeTimer.restart();
        }
        onSaveFailed: {
            content.noticeText = "";
            content.errorText = "Could not save this file";
        }
    }

    Timer {
        id: noticeTimer
        interval: 3000
        onTriggered: content.noticeText = ""
    }

    Process {
        id: imageConverter
        stdout: StdioCollector { waitForEnd: false }
        stderr: StdioCollector {
            waitForEnd: false
            onDataChanged: {
                const message = String(this.text || "").trim();
                if (message) content.errorText = message.split("\n")[0];
            }
        }
        onExited: function(exitCode) {
            if (exitCode === 0) {
                content.convertedImage = "file://" + content.conversionPath;
                return;
            }
            content.conversionPath = "";
            if (!content.errorText) {
                content.errorText = "Could not display this image";
            }
        }
    }

    Process {
        id: imageCleanup
        stdout: StdioCollector { waitForEnd: false }
        stderr: StdioCollector { waitForEnd: false }
    }

    // Offscreen compositor: original image first, then the same stroke list
    // used by the on-screen annotation layer, exported at source resolution.
    Canvas {
        id: exportCanvas
        width: content.croppedSize().width
        height: content.croppedSize().height
        visible: false
        contextType: "2d"
        renderTarget: Canvas.Image
        renderStrategy: Canvas.Immediate
        canvasSize: content.croppedSize()

        onImageLoaded: exportCanvas.requestPaint()

        onPaint: {
            const ctx = exportCanvas.getContext("2d");
            const w = exportCanvas.canvasSize.width;
            const h = exportCanvas.canvasSize.height;
            ctx.clearRect(0, 0, w, h);
            if (exportCanvas.isImageLoaded(String(content.imageSource()))) {
                ctx.drawImage(
                    String(content.imageSource()),
                    content.cropRect.x * content.imageWidth,
                    content.cropRect.y * content.imageHeight,
                    content.cropRect.w * content.imageWidth,
                    content.cropRect.h * content.imageHeight,
                    0, 0, w, h
                );
                content.paintStrokes(ctx, w, h, 1);
            }
        }

        onPainted: {
            if (!content.exportingImage) return;
            if (!exportCanvas.isImageLoaded(content.imageSource())) return;
            content.exportingImage = false;
            const saved = exportCanvas.save(content.editedPath(), content.croppedSize());
            if (saved) {
                content.dirty = false;
                content.noticeText = "Saved " + content.baseName(
                    content.editedPath()
                );
                noticeTimer.restart();
            } else {
                content.errorText = "Could not save the edited image";
            }
        }
    }

    Item {
        id: surface
        anchors.fill: parent
        transformOrigin: Item.Center
        scale: window.windowScale
        opacity: window.windowOpacity

        // The glass region uses the same rounding as the visible frame.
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
            name: "viewer"
            size: 26
        }

        Text {
            visible: !window.nativeDecorations
            anchors {
                left: titleIcon.right
                leftMargin: KM.Metrics.spaceSm
                right: windowControls.left
                rightMargin: KM.Metrics.spaceSm
                verticalCenter: titleStrip.verticalCenter
            }
            text: "Krystal Viewer — " + content.baseName(content.filePath)
            elide: Text.ElideMiddle
            color: KM.Palette.foreground
            font {
                pixelSize: 13
                bold: true
            }
        }

        WindowControls {
            id: windowControls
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
            id: toolbar
            anchors {
                left: parent.left
                right: parent.right
                top: window.nativeDecorations ? parent.top : titleStrip.bottom
            }
            height: KM.Metrics.barHeight
            visible: !window.collapsed

            Text {
                anchors {
                    left: parent.left
                    leftMargin: KM.Metrics.spaceMd
                    right: toolbarActions.left
                    rightMargin: KM.Metrics.spaceMd
                    verticalCenter: parent.verticalCenter
                }
                text: KM.Viewer.labelFor(content.kind) + "  ·  "
                    + content.baseName(content.filePath)
                    + (content.dirty ? "  •" : "")
                elide: Text.ElideMiddle
                color: KM.Palette.foreground
                opacity: 0.85
                font.pixelSize: 12
            }

            Row {
                id: toolbarActions
                anchors {
                    right: parent.right
                    rightMargin: KM.Metrics.spaceSm
                    verticalCenter: parent.verticalCenter
                }
                spacing: KM.Metrics.spaceXs

                Rectangle {
                    visible: content.kind === "text"
                    width: 64
                    height: 28
                    radius: 6
                    color: saveMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint
                    border {
                        width: 1
                        color: KM.Palette.pillBorder
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Save"
                        color: KM.Palette.foreground
                        font.pixelSize: 12
                    }

                    MouseArea {
                        id: saveMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.save()
                    }
                }

                Rectangle {
                    visible: content.kind === "image"
                    width: 28
                    height: 28
                    radius: 6
                    color: zoomOutMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint

                    Text {
                        anchors.centerIn: parent
                        text: "−"
                        color: KM.Palette.foreground
                        font.pixelSize: 15
                    }

                    MouseArea {
                        id: zoomOutMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.zoomBy(-0.25)
                    }
                }

                Rectangle {
                    visible: content.kind === "image"
                    width: 44
                    height: 28
                    radius: 6
                    color: fitMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint

                    Text {
                        anchors.centerIn: parent
                        text: Math.round(content.imageZoom * 100) + "%"
                        color: KM.Palette.foreground
                        font.pixelSize: 11
                    }

                    MouseArea {
                        id: fitMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.imageZoom = 1
                    }
                }

                Rectangle {
                    visible: content.kind === "image"
                    width: 28
                    height: 28
                    radius: 6
                    color: zoomInMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint

                    Text {
                        anchors.centerIn: parent
                        text: "+"
                        color: KM.Palette.foreground
                        font.pixelSize: 15
                    }

                    MouseArea {
                        id: zoomInMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.zoomBy(0.25)
                    }
                }
            }
        }

        Rectangle {
            id: editBar
            anchors {
                left: parent.left
                right: parent.right
                top: toolbar.bottom
            }
            height: 44
            visible: content.kind === "image" && !window.collapsed
            color: "transparent"

            Row {
                anchors {
                    left: parent.left
                    leftMargin: KM.Metrics.spaceMd
                    right: parent.right
                    rightMargin: KM.Metrics.spaceMd
                    verticalCenter: parent.verticalCenter
                }
                spacing: KM.Metrics.spaceXs

                Repeater {
                    model: [
                        { id: "view", label: "View" },
                        { id: "brush", label: "Brush" },
                        { id: "eraser", label: "Eraser" },
                        { id: "marker", label: "Marker" },
                        { id: "crop", label: "Crop" }
                    ]

                    Rectangle {
                        width: 52
                        height: 28
                        radius: 6
                        color: modelData.id === content.imageTool
                            ? KM.Palette.accent
                            : (toolMouse.containsMouse
                                ? KM.Palette.controlHover : KM.Palette.pillTint)
                        border {
                            width: 1
                            color: KM.Palette.pillBorder
                        }

                        Text {
                            anchors.centerIn: parent
                            text: modelData.label
                            color: modelData.id === content.imageTool
                                ? KM.Palette.surface : KM.Palette.foreground
                            font.pixelSize: 11
                        }

                        MouseArea {
                            id: toolMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: content.setTool(modelData.id)
                        }
                    }
                }

                Rectangle {
                    visible: content.imageTool !== "crop"
                    width: 1
                    height: 20
                    color: KM.Palette.pillBorder
                }

                Repeater {
                    model: ["#111111", "#ffffff", "#ff4d4d", "#ffcc33",
                        "#4dd2ff", "#66e06a"]

                    Rectangle {
                        visible: content.imageTool !== "eraser"
                            && content.imageTool !== "crop"
                        width: 18
                        height: 18
                        radius: 9
                        color: modelData
                        border {
                            width: content.brushColor === modelData ? 2 : 1
                            color: content.brushColor === modelData
                                ? KM.Palette.accent : KM.Palette.pillBorder
                        }

                        MouseArea {
                            anchors.fill: parent
                            onClicked: content.brushColor = modelData
                        }
                    }
                }

                Rectangle {
                    visible: content.imageTool !== "crop"
                    width: 1
                    height: 20
                    color: KM.Palette.pillBorder
                }

                Repeater {
                    model: [3, 8, 16, 28]

                    Rectangle {
                        visible: content.imageTool !== "crop"
                        width: 24
                        height: 24
                        radius: 6
                        color: content.brushSize === modelData
                            ? KM.Palette.accent
                            : (sizeMouse.containsMouse
                                ? KM.Palette.controlHover : KM.Palette.pillTint)

                        Text {
                            anchors.centerIn: parent
                            text: modelData
                            color: content.brushSize === modelData
                                ? KM.Palette.surface : KM.Palette.foreground
                            font.pixelSize: 10
                        }

                        MouseArea {
                            id: sizeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: content.brushSize = modelData
                        }
                    }
                }

                Rectangle {
                    visible: content.imageTool !== "crop"
                    width: 42
                    height: 28
                    radius: 6
                    enabled: content.strokeCount > 0
                    opacity: enabled ? 1 : 0.45
                    color: undoMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint
                    border {
                        width: 1
                        color: KM.Palette.pillBorder
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Undo"
                        color: KM.Palette.foreground
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: undoMouse
                        anchors.fill: parent
                        enabled: parent.enabled
                        hoverEnabled: true
                        onClicked: content.undoStroke()
                    }
                }

                Rectangle {
                    visible: content.imageTool !== "crop"
                    width: 42
                    height: 28
                    radius: 6
                    enabled: content.strokeCount > 0
                    opacity: enabled ? 1 : 0.45
                    color: clearMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint
                    border {
                        width: 1
                        color: KM.Palette.pillBorder
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Clear"
                        color: KM.Palette.foreground
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: clearMouse
                        anchors.fill: parent
                        enabled: parent.enabled
                        hoverEnabled: true
                        onClicked: content.clearStrokes()
                    }
                }

                Rectangle {
                    visible: content.imageTool === "crop"
                    width: 56
                    height: 28
                    radius: 6
                    enabled: content.pendingCrop.w > 0 && content.pendingCrop.h > 0
                    opacity: enabled ? 1 : 0.45
                    color: cropApplyMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint
                    border {
                        width: 1
                        color: KM.Palette.pillBorder
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Apply"
                        color: KM.Palette.foreground
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: cropApplyMouse
                        anchors.fill: parent
                        enabled: parent.enabled
                        hoverEnabled: true
                        onClicked: content.applyCrop()
                    }
                }

                Rectangle {
                    visible: content.imageTool === "crop"
                    width: 52
                    height: 28
                    radius: 6
                    color: cropResetMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint
                    border {
                        width: 1
                        color: KM.Palette.pillBorder
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Reset"
                        color: KM.Palette.foreground
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: cropResetMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.resetCrop()
                    }
                }

                Rectangle {
                    visible: content.imageTool === "crop"
                    width: 52
                    height: 28
                    radius: 6
                    color: cropCancelMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint
                    border {
                        width: 1
                        color: KM.Palette.pillBorder
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Cancel"
                        color: KM.Palette.foreground
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: cropCancelMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.cancelCrop()
                    }
                }

                Rectangle {
                    width: 48
                    height: 28
                    radius: 6
                    color: saveImageMouse.containsMouse
                        ? KM.Palette.controlHover : KM.Palette.pillTint
                    border {
                        width: 1
                        color: KM.Palette.pillBorder
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "Save"
                        color: KM.Palette.foreground
                        font.pixelSize: 10
                    }

                    MouseArea {
                        id: saveImageMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.saveImage()
                    }
                }
            }
        }

        Rectangle {
            id: body
            anchors {
                left: parent.left
                right: parent.right
                top: editBar.visible ? editBar.bottom : toolbar.bottom
                bottom: mediaBar.visible ? mediaBar.top : parent.bottom
                leftMargin: KM.Metrics.spaceMd
                rightMargin: KM.Metrics.spaceMd
                topMargin: KM.Metrics.spaceXs
                bottomMargin: mediaBar.visible
                    ? KM.Metrics.spaceXs : KM.Metrics.spaceMd
            }
            visible: !window.collapsed
            radius: KM.Metrics.radius
            color: KM.Palette.glass ? KM.Palette.pillTint : KM.Palette.surface
            border {
                width: 1
                color: KM.Palette.pillBorder
            }
            clip: true

            // Visuals stay inside this inset, centered viewport so a 100%
            // image or video cannot touch the rounded blur region behind it.
            Item {
                id: viewport
                anchors {
                    fill: parent
                    margins: KM.Metrics.spaceMd
                }
                visible: content.kind === "image" || content.kind === "video"
                clip: true
            }

            Flickable {
                id: editorFlick
                anchors {
                    fill: parent
                    margins: KM.Metrics.spaceSm
                }
                visible: content.kind === "text"

                clip: true
                flickableDirection: Flickable.VerticalFlick
                boundsBehavior: Flickable.StopAtBounds
                contentWidth: width
                contentHeight: Math.max(height, textEditor.implicitHeight)

                TextEdit {
                    id: textEditor
                    width: editorFlick.width
                    font {
                        family: "monospace"
                        pixelSize: 13
                    }
                    wrapMode: TextEdit.Wrap
                    color: KM.Palette.foreground
                    selectByMouse: true
                    selectedTextColor: KM.Palette.surface
                    selectionColor: KM.Palette.accent

                    onTextChanged: {
                        if (!content.loadingText) content.dirty = true;
                    }
                    Keys.onPressed: event => {
                        const control = event.modifiers & Qt.ControlModifier;
                        if (control && event.key === Qt.Key_S) {
                            content.save();
                            event.accepted = true;
                        }
                    }
                }
            }

            Image {
                id: preview
                anchors.centerIn: viewport
                width: viewport.width * content.imageZoom
                height: viewport.height * content.imageZoom
                visible: content.kind === "image" && !annotation.visible
                source: content.kind === "image" ? content.imageSource() : ""
                fillMode: Image.PreserveAspectFit
                smooth: true
                cache: false

                onStatusChanged: {
                    if (preview.status === Image.Ready) {
                        content.imageWidth = preview.sourceSize.width;
                        content.imageHeight = preview.sourceSize.height;
                        content.loadEditImage();
                    }
                    if (preview.status === Image.Error
                        && !content.convertedImage && !content.conversionPath) {
                        content.convertImage();
                    }
                }
            }

            Canvas {
                id: annotation
                anchors.centerIn: viewport
                width: content.displayedImageSize().width
                height: content.displayedImageSize().height
                visible: content.kind === "image" && content.editImageReady
                    && (content.imageTool !== "view" || content.strokeCount > 0
                        || !content.isFullCrop())
                z: 2
                contextType: "2d"
                renderTarget: Canvas.Image
                renderStrategy: Canvas.Immediate

                // Drawing the source here as well as the strokes makes the
                // eraser visible immediately instead of only in the export.
                onImageLoaded: {
                    content.editImageReady = true;
                    annotation.requestPaint();
                }

                onPaint: {
                    const ctx = annotation.getContext("2d");
                    ctx.clearRect(0, 0, annotation.width, annotation.height);
                    if (!annotation.isImageLoaded(content.imageSource())) return;
                    ctx.drawImage(
                        String(content.imageSource()),
                        content.cropRect.x * content.imageWidth,
                        content.cropRect.y * content.imageHeight,
                        content.cropRect.w * content.imageWidth,
                        content.cropRect.h * content.imageHeight,
                        0, 0, annotation.width, annotation.height
                    );
                    const sourceHeight = Math.max(1,
                        content.imageHeight * content.cropRect.h);
                    content.paintStrokes(ctx, annotation.width,
                        annotation.height,
                        annotation.height / sourceHeight);
                }

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton

                    onPressed: function(mouse) {
                        if (content.imageTool === "view") return;
                        content.beginStroke(mouse.x, mouse.y);
                        mouse.accepted = true;
                    }
                    onPositionChanged: function(mouse) {
                        if (content.imageTool !== "view"
                            && (mouse.buttons & Qt.LeftButton)) {
                            content.extendStroke(mouse.x, mouse.y);
                        }
                    }
                    onWheel: function(wheel) {
                        content.zoomBy(wheel.angleDelta.y > 0 ? 0.25 : -0.25);
                        wheel.accepted = true;
                    }
                }
            }

            Item {
                id: cropOverlay
                anchors.centerIn: viewport
                width: content.displayedImageSize().width
                height: content.displayedImageSize().height
                visible: content.kind === "image" && content.editImageReady
                    && content.imageTool === "crop"
                z: 3
                clip: true

                property real startX: -1
                property real startY: -1
                property rect selection: Qt.rect(
                    content.pendingCrop.x * width,
                    content.pendingCrop.y * height,
                    Math.max(1, content.pendingCrop.w * width),
                    Math.max(1, content.pendingCrop.h * height)
                )

                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton

                    onPressed: function(mouse) {
                        cropOverlay.startX = mouse.x;
                        cropOverlay.startY = mouse.y;
                        content.pendingCrop = { x: 0, y: 0, w: 0, h: 0 };
                        mouse.accepted = true;
                    }
                    onPositionChanged: function(mouse) {
                        if (cropOverlay.startX < 0) return;
                        content.updatePendingCrop(cropOverlay.startX,
                            cropOverlay.startY, mouse.x, mouse.y, width, height);
                    }
                    onReleased: function(mouse) {
                        if (cropOverlay.startX < 0) return;
                        content.updatePendingCrop(cropOverlay.startX,
                            cropOverlay.startY, mouse.x, mouse.y, width, height);
                        cropOverlay.startX = -1;
                        cropOverlay.startY = -1;
                    }
                    onWheel: function(wheel) {
                        content.zoomBy(wheel.angleDelta.y > 0 ? 0.25 : -0.25);
                        wheel.accepted = true;
                    }
                }

                Rectangle {
                    x: 0
                    y: 0
                    width: parent.width
                    height: Math.max(0, cropOverlay.selection.y)
                    color: "#99000000"
                }

                Rectangle {
                    x: 0
                    y: cropOverlay.selection.y + cropOverlay.selection.height
                    width: parent.width
                    height: Math.max(0,
                        parent.height - cropOverlay.selection.y
                        - cropOverlay.selection.height)
                    color: "#99000000"
                }

                Rectangle {
                    x: 0
                    y: cropOverlay.selection.y
                    width: Math.max(0, cropOverlay.selection.x)
                    height: cropOverlay.selection.height
                    color: "#99000000"
                }

                Rectangle {
                    x: cropOverlay.selection.x + cropOverlay.selection.width
                    y: cropOverlay.selection.y
                    width: Math.max(0,
                        parent.width - cropOverlay.selection.x
                        - cropOverlay.selection.width)
                    height: cropOverlay.selection.height
                    color: "#99000000"
                }

                Rectangle {
                    x: cropOverlay.selection.x
                    y: cropOverlay.selection.y
                    width: cropOverlay.selection.width
                    height: cropOverlay.selection.height
                    color: "transparent"
                    border {
                        width: 2
                        color: KM.Palette.accent
                    }
                }

                Repeater {
                    model: [
                        { x: 0, y: 0 }, { x: 1, y: 0 },
                        { x: 0, y: 1 }, { x: 1, y: 1 }
                    ]

                    Rectangle {
                        x: cropOverlay.selection.x
                            + modelData.x * cropOverlay.selection.width - 4
                        y: cropOverlay.selection.y
                            + modelData.y * cropOverlay.selection.height - 4
                        width: 8
                        height: 8
                        radius: 2
                        color: KM.Palette.accent
                        border {
                            width: 1
                            color: KM.Palette.surface
                        }
                    }
                }
            }

            MouseArea {
                anchors.fill: viewport
                visible: content.kind === "image"
                hoverEnabled: true
                onWheel: function(wheel) {
                    content.zoomBy(wheel.angleDelta.y > 0 ? 0.25 : -0.25);
                    wheel.accepted = true;
                }
            }

            Video {
                id: player
                anchors.fill: viewport
                visible: content.kind === "video"
                source: (content.kind === "video" || content.kind === "audio")
                    ? content.fileUrl(content.filePath) : ""
                fillMode: VideoOutput.PreserveAspectFit
                loops: 1

                onErrorOccurred: function(error, errorString) {
                    content.errorText = "Could not play: " + errorString;
                }
            }

            // Audio keeps the same player alive but replaces the empty video
            // output with a calm, readable card.
            Item {
                visible: content.kind === "audio"
                anchors.centerIn: parent
                width: Math.min(320, parent.width - KM.Metrics.spaceLg * 2)
                height: 180

                Rectangle {
                    anchors.fill: parent
                    radius: KM.Metrics.radius
                    color: KM.Palette.glass ? KM.Palette.pillTint : KM.Palette.surface
                    border {
                        width: 1
                        color: KM.Palette.pillBorder
                    }
                }

                Text {
                    anchors {
                        top: parent.top
                        topMargin: KM.Metrics.spaceMd
                        horizontalCenter: parent.horizontalCenter
                    }
                    text: "♫"
                    color: KM.Palette.accent
                    font.pixelSize: 56
                }

                Text {
                    anchors {
                        left: parent.left
                        right: parent.right
                        bottom: parent.bottom
                        bottomMargin: KM.Metrics.spaceMd
                    }
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideMiddle
                    text: content.baseName(content.filePath)
                    color: KM.Palette.foreground
                    font.pixelSize: 13
                }
            }
        }

        // Clicking anywhere in the content area activates the window in the
        // compositor. Restore QML focus to the editor or media key sink while
        // letting the click continue to the item underneath it.
        MouseArea {
            anchors.fill: body
            z: 3
            visible: !window.collapsed
            propagateComposedEvents: true
            onPressed: function(mouse) {
                if (content.kind === "text") textEditor.forceActiveFocus();
                else keySink.forceActiveFocus();
                mouse.accepted = false;
            }
        }

        Rectangle {
            id: mediaBar
            anchors {
                left: parent.left
                right: parent.right
                bottom: parent.bottom
                leftMargin: KM.Metrics.spaceMd
                rightMargin: KM.Metrics.spaceMd
                bottomMargin: KM.Metrics.spaceMd
            }
            height: 52
            visible: content.kind === "video" || content.kind === "audio"
            radius: KM.Metrics.radius
            color: KM.Palette.glass ? KM.Palette.pillTint : KM.Palette.surface
            border {
                width: 1
                color: KM.Palette.pillBorder
            }

            Row {
                anchors {
                    fill: parent
                    margins: KM.Metrics.spaceSm
                }
                spacing: KM.Metrics.spaceSm

                Rectangle {
                    width: 36
                    height: 36
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 6
                    color: playMouse.containsMouse
                        ? KM.Palette.controlHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: player.playbackState === MediaPlayer.PlayingState
                            ? "❚❚" : "▶"
                        color: KM.Palette.foreground
                        font.pixelSize: 14
                    }

                    MouseArea {
                        id: playMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: content.togglePlayback()
                    }
                }

                Rectangle {
                    width: Math.max(80, mediaBar.width - 226)
                    height: 6
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 3
                    color: KM.Palette.controlHover

                    Rectangle {
                        width: player.duration > 0
                            ? parent.width * Math.max(0, Math.min(1,
                                player.position / player.duration)) : 0
                        height: parent.height
                        radius: parent.radius
                        color: KM.Palette.accent
                    }

                    MouseArea {
                        anchors.fill: parent
                        onClicked: function(mouse) {
                            content.seekRatio(mouse.x / parent.width);
                        }
                    }
                }

                Text {
                    width: 92
                    anchors.verticalCenter: parent.verticalCenter
                    horizontalAlignment: Text.AlignRight
                    text: content.formatTime(player.position) + " / "
                        + content.formatTime(player.duration)
                    color: KM.Palette.foreground
                    opacity: 0.75
                    font.pixelSize: 11
                }

                Rectangle {
                    width: 32
                    height: 32
                    anchors.verticalCenter: parent.verticalCenter
                    radius: 6
                    color: muteMouse.containsMouse
                        ? KM.Palette.controlHover : "transparent"

                    Text {
                        anchors.centerIn: parent
                        text: player.muted ? "🔇" : "🔊"
                        color: KM.Palette.foreground
                        font.pixelSize: 13
                    }

                    MouseArea {
                        id: muteMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        onClicked: player.muted = !player.muted
                    }
                }
            }
        }

        Text {
            anchors {
                left: parent.left
                leftMargin: KM.Metrics.spaceMd
                bottom: parent.bottom
                bottomMargin: KM.Metrics.spaceXs
            }
            visible: !!content.errorText && !window.collapsed
            text: content.errorText
            color: KM.Palette.dangerHover
            font.pixelSize: 11
        }

        Text {
            anchors {
                right: parent.right
                rightMargin: KM.Metrics.spaceMd
                bottom: parent.bottom
                bottomMargin: KM.Metrics.spaceXs
            }
            visible: !!content.noticeText && !content.errorText && !window.collapsed
            text: content.noticeText
            color: KM.Palette.foreground
            opacity: 0.7
            font.pixelSize: 11
        }

        Item {
            id: keySink
            anchors.fill: parent
            visible: !window.collapsed
            focus: true
            Keys.enabled: true
            Keys.onPressed: event => {
                const control = event.modifiers & Qt.ControlModifier;
                if (control && event.key === Qt.Key_S) {
                    content.save();
                    event.accepted = true;
                    return true;
                }
                if (control && event.key === Qt.Key_Z
                    && content.kind === "image") {
                    content.undoStroke();
                    event.accepted = true;
                    return true;
                }
                if (event.key === Qt.Key_Space
                    && (content.kind === "video" || content.kind === "audio")) {
                    content.togglePlayback();
                    event.accepted = true;
                    return true;
                }
                if (event.key === Qt.Key_Left && player.seekable) {
                    content.seekBy(-5000);
                    event.accepted = true;
                    return true;
                }
                if (event.key === Qt.Key_Right && player.seekable) {
                    content.seekBy(5000);
                    event.accepted = true;
                    return true;
                }
                if (event.key === Qt.Key_Escape) {
                    window.requestClose();
                    event.accepted = true;
                    return true;
                }
                return false;
            }
        }
    }

    Connections {
        target: window
        function onIsClosedChanged() {
            if (!window.isClosed) return;
            player.stop();
            if (content.conversionPath) {
                imageCleanup.exec(["/usr/bin/rm", "-f", content.conversionPath]);
            }
            console.log("[KrystalOS] viewer closed");
        }
    }

    Component.onCompleted: {
        if (content.kind === "image" && !content.directImageExt()) {
            content.convertImage();
        }
        if (content.kind === "text") {
            textEditor.forceActiveFocus();
        } else {
            keySink.forceActiveFocus();
            if (content.kind === "video" || content.kind === "audio") {
                player.play();
            }
        }
    }
}
