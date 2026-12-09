// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Calendar and clock page.
import QtQuick
import qs.common as KM

KM.KrystalSettingsPage {
    title: "Calendar & clock"
    description: "Formats and the blocks shown in the calendar popup."

    KM.KrystalSettingsSection {
        title: "Formats"

        KM.KrystalSettingsTextField {
            label: "Calendar clock"
            description: "Large header time format."
            value: KM.KrystalPanelTheme.calendarClockFormat
            placeholder: "HH:mm"
            onCommitted: value => {
                if (value.length > 0) {
                    KM.KrystalPanelTheme.calendarClockFormat = value;
                    KM.KrystalSettings.save();
                }
            }
        }

        KM.KrystalSettingsTextField {
            label: "Calendar date"
            value: KM.KrystalPanelTheme.calendarDateFormat
            placeholder: "dddd, d MMMM yyyy"
            onCommitted: value => {
                if (value.length > 0) {
                    KM.KrystalPanelTheme.calendarDateFormat = value;
                    KM.KrystalSettings.save();
                }
            }
        }
    }

    KM.KrystalSettingsSection {
        title: "Size"

        KM.KrystalSettingsSlider {
            label: "Calendar width"
            from: 480
            to: 900
            step: 10
            suffix: " px"
            value: KM.KrystalPanelTheme.calendarWidth
            onMoved: value => {
                KM.KrystalPanelTheme.calendarWidth = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Calendar height"
            from: 400
            to: 700
            step: 10
            suffix: " px"
            value: KM.KrystalPanelTheme.calendarHeight
            onMoved: value => {
                KM.KrystalPanelTheme.calendarHeight = value;
                KM.KrystalSettings.save();
            }
        }
    }

    KM.KrystalSettingsSection {
        title: "Content"

        KM.KrystalSettingsToggle {
            label: "Notification column"
            value: KM.KrystalPanelTheme.showCalendarNotifications
            onToggled: value => {
                KM.KrystalPanelTheme.showCalendarNotifications = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsToggle {
            label: "Media footer"
            value: KM.KrystalPanelTheme.showCalendarMedia
            onToggled: value => {
                KM.KrystalPanelTheme.showCalendarMedia = value;
                KM.KrystalSettings.save();
            }
        }
    }
}
