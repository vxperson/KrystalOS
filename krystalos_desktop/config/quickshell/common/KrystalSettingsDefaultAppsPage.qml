// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Default applications page. Choices come from the installed desktop entries.
import QtQuick
import qs.common as KM

KM.KrystalSettingsPage {
    title: "Default apps"
    description: "Preferred applications for common actions. Empty means the system default."

    KM.KrystalSettingsSection {
        title: "Applications"

        Repeater {
            model: KM.KrystalDefaultApps.fields

            KM.KrystalSettingsAppPicker {
                required property int index
                readonly property var field: KM.KrystalDefaultApps.fields[index]
                width: parent.width
                label: field.label
                description: field.description
                value: KM.KrystalDefaultApps.value(field.key)
                onSelected: value => {
                    KM.KrystalDefaultApps.setValue(field.key, value);
                    KM.KrystalSettings.save();
                }
            }
        }
    }

    KM.KrystalSettingsSection {
        title: "Notes"

        Text {
            width: parent.width
            text: "KrystalOS launchers use these preferences where an action does not already name an application. The system-wide XDG defaults remain managed by your desktop environment."
            color: KM.Palette.foreground
            opacity: 0.55
            font.pixelSize: 10
            wrapMode: Text.Wrap
        }
    }
}
