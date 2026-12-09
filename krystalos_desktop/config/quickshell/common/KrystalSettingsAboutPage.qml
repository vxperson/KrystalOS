// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// About and maintenance page.
import QtQuick
import Quickshell
import qs.common as KM

KM.KrystalSettingsPage {
    title: "About"
    description: "Krystal Settings and the live KrystalOS session."

    KM.KrystalSettingsSection {
        title: "KrystalOS"

        Text {
            text: "Krystal Settings " + KM.KrystalSettings.version
            color: KM.Palette.foreground
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }

        Text {
            width: parent.width
            text: "Mode: " + KM.Environment.mode
                + "   Compositor: " + KM.Environment.compositor
            color: KM.Palette.foreground
            opacity: 0.55
            font.pixelSize: 10
        }

        Text {
            width: parent.width
            text: "Panels, popups and the dock are QML views over shared settings; changes apply immediately and are saved to the user config."
            color: KM.Palette.foreground
            opacity: 0.55
            font.pixelSize: 10
            wrapMode: Text.Wrap
        }
    }

    KM.KrystalSettingsSection {
        title: "Storage"

        Text {
            width: parent.width
            text: KM.KrystalDockPins.configHome
                ? KM.KrystalDockPins.configHome + "/krystalos/settings.json"
                : "User config directory unavailable"
            color: KM.Palette.foreground
            opacity: 0.55
            font.pixelSize: 10
            wrapMode: Text.Wrap
        }
    }

    KM.KrystalSettingsSection {
        title: "Maintenance"

        KM.KrystalSettingsButton {
            label: "Reset all settings"
            destructive: true
            onClicked: KM.KrystalSettings.reset()
        }
    }
}
