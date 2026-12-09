// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Desktop recording and screenshotting preview. Values are local until the
// capture backend is wired.
import QtQuick
import qs.common as KM

KM.KrystalSettingsPage {
    title: "Recording & screenshots"
    description: "Capture defaults for screenshots, recordings and replay clips."

    property string screenshotFormat: "png"
    property bool copyScreenshots: true
    property string screenshotFolder: "~/Pictures"
    property int recordingFps: 60
    property bool recordAudio: true
    property bool replayEnabled: true
    property int clipSeconds: 60

    KM.KrystalSettingsSection {
        title: "Screenshots  ·  preview"

        KM.KrystalSettingsChoice {
            label: "File format"
            options: [
                { label: "PNG", value: "png" },
                { label: "JPEG", value: "jpeg" },
                { label: "WebP", value: "webp" }
            ]
            value: screenshotFormat
            onSelected: value => screenshotFormat = value
        }

        KM.KrystalSettingsToggle {
            label: "Copy to clipboard"
            description: "Also place the saved image on the clipboard."
            value: copyScreenshots
            onToggled: value => copyScreenshots = value
        }

        KM.KrystalSettingsTextField {
            label: "Screenshot folder"
            value: screenshotFolder
            placeholder: "~/Pictures"
            onCommitted: value => screenshotFolder = value
        }
    }

    KM.KrystalSettingsSection {
        title: "Recording  ·  preview"

        KM.KrystalSettingsSlider {
            label: "Frame rate"
            from: 24
            to: 144
            step: 1
            suffix: " fps"
            value: recordingFps
            onMoved: value => recordingFps = value
        }

        KM.KrystalSettingsToggle {
            label: "Record audio"
            description: "Capture desktop and microphone channels."
            value: recordAudio
            onToggled: value => recordAudio = value
        }

        KM.KrystalSettingsToggle {
            label: "Replay buffer"
            description: "Keep recent footage ready to save as a clip."
            value: replayEnabled
            onToggled: value => replayEnabled = value
        }

        KM.KrystalSettingsSlider {
            label: "Clip length"
            from: 15
            to: 300
            step: 5
            suffix: " s"
            value: clipSeconds
            onMoved: value => clipSeconds = value
        }
    }

    KM.KrystalSettingsSection {
        title: "Status"

        Text {
            width: parent.width
            text: "Preview only. Screenshot, screen recording and replay capture will be connected to the capture service in a later pass."
            color: KM.Palette.foreground
            opacity: 0.5
            font.pixelSize: 10
            wrapMode: Text.Wrap
        }
    }
}
