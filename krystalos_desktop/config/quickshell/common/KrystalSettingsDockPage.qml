// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Dock page: placement, geometry, hover and search-bar sizing.
import QtQuick
import qs.common as KM

KM.KrystalSettingsPage {
    title: "Dock"
    description: "Application dock placement, icon geometry and interaction."

    KM.KrystalSettingsSection {
        title: "General"

        KM.KrystalSettingsToggle {
            label: "Show dock"
            value: KM.KrystalDockSettings.enabled
            onToggled: value => {
                KM.KrystalDockSettings.enabled = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsChoice {
            label: "Dock position"
            options: [
                { label: "Bottom", value: "bottom" },
                { label: "Top", value: "top" },
                { label: "Left", value: "left" },
                { label: "Right", value: "right" }
            ]
            value: KM.KrystalDockSettings.edge
            onSelected: value => {
                KM.KrystalDockSettings.edge = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsToggle {
            label: "Tooltips"
            description: "Show application names on hover."
            value: KM.KrystalDockSettings.showTooltips
            onToggled: value => {
                KM.KrystalDockSettings.showTooltips = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsToggle {
            label: "Smart hide"
            description: "Slide the dock away until the pointer reaches the screen edge."
            value: KM.KrystalDockSettings.smartHide
            onToggled: value => {
                KM.KrystalDockSettings.smartHide = value;
                KM.KrystalSettings.save();
            }
        }
    }

    KM.KrystalSettingsSection {
        title: "Size"

        KM.KrystalSettingsSlider {
            label: "Dock height"
            from: 52
            to: 96
            step: 1
            suffix: " px"
            value: KM.KrystalDockSettings.height
            onMoved: value => {
                KM.KrystalDockSettings.height = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Backplate size"
            from: 38
            to: 68
            step: 1
            suffix: " px"
            value: KM.KrystalDockSettings.backplateSize
            onMoved: value => {
                KM.KrystalDockSettings.backplateSize = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Icon size"
            from: 24
            to: 54
            step: 1
            suffix: " px"
            value: KM.KrystalDockSettings.iconSize
            onMoved: value => {
                KM.KrystalDockSettings.iconSize = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Icon radius"
            from: 0
            to: 30
            step: 1
            suffix: " px"
            value: KM.KrystalDockSettings.iconRadius
            onMoved: value => {
                KM.KrystalDockSettings.iconRadius = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Spacing"
            from: 2
            to: 24
            step: 1
            suffix: " px"
            value: KM.KrystalDockSettings.spacing
            onMoved: value => {
                KM.KrystalDockSettings.spacing = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Hover scale"
            from: 1.0
            to: 1.3
            step: 0.01
            decimals: 2
            value: KM.KrystalDockSettings.hoverScale
            onMoved: value => {
                KM.KrystalDockSettings.hoverScale = value;
                KM.KrystalSettings.save();
            }
        }
    }

    KM.KrystalSettingsSection {
        title: "Search bar"

        KM.KrystalSettingsSlider {
            label: "Search bar width"
            from: 120
            to: 300
            step: 2
            suffix: " px"
            value: KM.KrystalDockSettings.searchBarWidth
            onMoved: value => {
                KM.KrystalDockSettings.searchBarWidth = value;
                KM.KrystalSettings.save();
            }
        }

        KM.KrystalSettingsSlider {
            label: "Search bar height"
            from: 28
            to: 52
            step: 1
            suffix: " px"
            value: KM.KrystalDockSettings.searchBarHeight
            onMoved: value => {
                KM.KrystalDockSettings.searchBarHeight = value;
                KM.KrystalSettings.save();
            }
        }
    }
}
