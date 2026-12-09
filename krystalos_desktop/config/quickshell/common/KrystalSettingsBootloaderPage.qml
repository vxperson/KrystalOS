// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Bootloader settings. Firmware and boot manager are detected read-only;
// writing the menu configuration needs a privileged backend and stays preview
// until that helper exists.
import QtQuick
import Quickshell
import Quickshell.Io
import qs.common as KM

KM.KrystalSettingsPage {
    id: page

    title: "Bootloader"
    description: "Startup entries, menu timing and boot appearance."

    property int bootTimeout: 5
    property string defaultEntry: "KrystalOS"
    property bool secureBoot: false
    property bool splash: true
    property string firmware: "Detecting…"
    property string bootManager: "Detecting…"

    Process {
        id: detect
        command: [
            "bash", "-c",
            "if [ -d /sys/firmware/efi ]; then echo firmware=UEFI; "
                + "else echo firmware=BIOS; fi; "
                + "if [ -f /boot/loader/loader.conf ]; then echo boot=systemd-boot; "
                + "elif [ -f /etc/default/grub ] || [ -f /boot/grub/grub.cfg ]; "
                + "then echo boot=GRUB; else echo boot=Unknown; fi"
        ]
        running: false

        stdout: SplitParser {
            onRead: line => {
                const value = String(line).trim();
                if (value.indexOf("firmware=") === 0)
                    page.firmware = value.substring(9);
                else if (value.indexOf("boot=") === 0)
                    page.bootManager = value.substring(5);
            }
        }
    }

    Component.onCompleted: detect.running = true

    KM.KrystalSettingsSection {
        title: "Detected system"

        Text {
            width: parent.width
            text: "Firmware: " + page.firmware
            color: KM.Palette.foreground
            font.pixelSize: 12
        }

        Text {
            width: parent.width
            text: "Boot manager: " + page.bootManager
            color: KM.Palette.foreground
            opacity: 0.55
            font.pixelSize: 10
        }
    }

    KM.KrystalSettingsSection {
        title: "Boot menu  ·  preview"

        KM.KrystalSettingsSlider {
            label: "Menu timeout"
            description: "Seconds before the default entry starts."
            from: 0
            to: 30
            step: 1
            suffix: " s"
            value: bootTimeout
            onMoved: value => bootTimeout = value
        }

        KM.KrystalSettingsChoice {
            label: "Default entry"
            options: [
                { label: "KrystalOS", value: "KrystalOS" },
                { label: "Fallback", value: "KrystalOS (fallback)" },
                { label: "Windows", value: "Windows" }
            ]
            value: defaultEntry
            onSelected: value => defaultEntry = value
        }
    }

    KM.KrystalSettingsSection {
        title: "Security and appearance  ·  preview"

        KM.KrystalSettingsToggle {
            label: "Secure Boot"
            description: "Require signed boot components."
            value: secureBoot
            onToggled: value => secureBoot = value
        }

        KM.KrystalSettingsToggle {
            label: "Boot splash"
            description: "Show the KrystalOS logo while starting."
            value: splash
            onToggled: value => splash = value
        }
    }

    KM.KrystalSettingsSection {
        title: "Status"

        Text {
            width: parent.width
            text: "Preview only. Bootloader detection and writing will be added once the privileged backend is available."
            color: KM.Palette.foreground
            opacity: 0.5
            font.pixelSize: 10
            wrapMode: Text.Wrap
        }
    }
}
