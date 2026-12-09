// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Panel page: placement, sizes, visible elements and clock format.
import QtQuick
import qs.common as KM

KM.KrystalSettingsPage {
    title: "Panel"
    description: "Position, dimensions and which elements appear in the top bar."

    KM.KrystalSettingsSection {
        title: "Placement"

        KM.KrystalSettingsChoice {
            label: "Panel position"
            options: [
                { label: "Top", value: "top" },
                { label: "Bottom", value: "bottom" }
            ]
            value: KM.KrystalPanelTheme.edge
            onSelected: value => {
                KM.KrystalPanelTheme.edge = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Panel height"
            from: 28
            to: 56
            step: 1
            suffix: " px"
            value: KM.KrystalPanelTheme.panelHeight
            onMoved: value => {
                KM.KrystalPanelTheme.panelHeight = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Pill height"
            from: 20
            to: 42
            step: 1
            suffix: " px"
            value: KM.KrystalPanelTheme.pillHeight
            onMoved: value => {
                KM.KrystalPanelTheme.pillHeight = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Side margin"
            from: 0
            to: 24
            step: 1
            suffix: " px"
            value: KM.KrystalPanelTheme.sideMargin
            onMoved: value => {
                KM.KrystalPanelTheme.sideMargin = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Font size"
            from: 9
            to: 16
            step: 1
            suffix: " px"
            value: KM.KrystalPanelTheme.fontSize
            onMoved: value => {
                KM.KrystalPanelTheme.fontSize = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Icon size"
            from: 10
            to: 22
            step: 1
            suffix: " px"
            value: KM.KrystalPanelTheme.iconSize
            onMoved: value => {
                KM.KrystalPanelTheme.iconSize = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Workspaces"
            from: 1
            to: 10
            step: 1
            value: KM.KrystalPanelTheme.workspaceCount
            onMoved: value => {
                KM.KrystalPanelTheme.workspaceCount = value;
                KM.KrystalSettings.save();
            }
        }
    }

    KM.KrystalSettingsSection {
        title: "Visible elements"

        KM.KrystalSettingsToggle {
            label: "App launcher"
            description: "Placeholder launcher at the far left."
            value: KM.KrystalPanelTheme.showLauncher
            onToggled: value => {
                KM.KrystalPanelTheme.showLauncher = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsToggle {
            label: "Workspaces"
            value: KM.KrystalPanelTheme.showWorkspaces
            onToggled: value => {
                KM.KrystalPanelTheme.showWorkspaces = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsToggle {
            label: "Calendar"
            value: KM.KrystalPanelTheme.showCalendar
            onToggled: value => {
                KM.KrystalPanelTheme.showCalendar = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsToggle {
            label: "App tray"
            value: KM.KrystalPanelTheme.showTray
            onToggled: value => {
                KM.KrystalPanelTheme.showTray = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsToggle {
            label: "Status monitor"
            value: KM.KrystalPanelTheme.showStatus
            onToggled: value => {
                KM.KrystalPanelTheme.showStatus = value;
                KM.KrystalSettings.save();
            }
        }
    }

    KM.KrystalSettingsSection {
        title: "Clock"

        KM.KrystalSettingsTextField {
            label: "Clock format"
            description: "Qt date/time format used in the centre pill."
            value: KM.KrystalPanelTheme.panelClockFormat
            placeholder: "ddd d MMM  HH:mm"
            onCommitted: value => {
                if (value.length > 0) {
                    KM.KrystalPanelTheme.panelClockFormat = value;
                    KM.KrystalSettings.save();
                }
            }
        }
    }
}
