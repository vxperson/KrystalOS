// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Light Mode entrypoint: sway compositor, liquid glass disabled.
import Quickshell
import Quickshell.Io
import QtQml
import QtQml.Models
import qs.common as KM

Scope {
    Component.onCompleted: {
        console.log(`[KrystalOS] shell ready — mode=${KM.Environment.mode}, glass=${KM.Environment.glass}`);
        console.log(`[KrystalOS] detected ${Quickshell.screens.length} screen(s)`);
    }

    IpcHandler {
        target: "dock"

        function open(menu: string): void { KM.KrystalDockState.open(menu); }
        function toggle(menu: string): void { KM.KrystalDockState.toggle(menu); }
        function close(): void { KM.KrystalDockState.close(); }
        function launch(app: string): void { KM.KrystalNativeApps.launch(app); }
        function panel(menu: string): void {
            KM.KrystalDockState.togglePanelPopup(menu);
        }
    }

    // Persistent native windows restore themselves through KrystalNativeApps.
    // Viewer is session-based, so the shell creates an untitled session here.
    Connections {
        target: KM.KrystalNativeApps
        function onLaunchRequested(appId) {
            if (appId === "viewer") KM.Viewer.openBlank();
        }
    }

    // Real installed applications are discovered from XDG desktop entries.
    KM.KrystalAppScanner {}

    // Start's Recommended section uses the real XDG recently-used list.
    KM.KrystalRecentScanner {}

    // Apps pinned from Start's context menu persist beside the three shell
    // controls in the dock.
    KM.KrystalDockPinsStore {}
    KM.KrystalSettingsStore {}

    // Same card, flat styling via KM.Palette/KM.Environment in Light Mode.
    Variants {
        model: Quickshell.screens
        KM.WallpaperWindow {}
    }

    Variants {
        model: Quickshell.screens
        KM.HelloCardWindow {}
    }

    // Light Mode has no backdrop-blur protocol, so Krystal Terminal uses its flat
    // base directly while keeping the same terminal behaviour and controls.
    Variants {
        model: Quickshell.screens
        KM.KrystalTerminalWindow {}
    }

    // Krystal Files uses the flat base here: sway has no backdrop-blur protocol.
    Variants {
        model: Quickshell.screens
        KM.KrystalFilesWindow {}
    }

    // Krystal Calculator uses the flat movable base in Light Mode, like the
    // other native KrystalOS apps.
    Variants {
        model: Quickshell.screens
        KM.KrystalCalculatorWindow {}
    }

    Variants {
        model: Quickshell.screens
        KM.KrystalSettingsWindow {}
    }

    // Krystal Viewer sessions are created on demand, using the flat base because
    // sway cannot provide backdrop blur or native decorations.
    Instantiator {
        model: KM.Viewer.sessions
        delegate: KM.KrystalViewerWindow {}
    }

    // Overlays first, dock last so the flat dock stays above the scrim and
    // can switch menus. The transparent catcher closes Start/Search on outside
    // clicks; the flyouts and dock stay above it.
    Variants {
        model: Quickshell.screens
        KM.KrystalFlyoutCatcherWindow {}
    }

    Variants {
        model: Quickshell.screens
        KM.KrystalLauncherWindow {}
    }

    Variants {
        model: Quickshell.screens
        KM.KrystalDashboardWindow {}
    }

    Variants {
        model: Quickshell.screens
        KM.KrystalDockPair {}
    }

    Variants {
        model: Quickshell.screens.length > 0 ? [Quickshell.screens[0]] : []
        KM.KrystalPanelWindow {}
    }

    Variants {
        model: Quickshell.screens.length > 0 ? [Quickshell.screens[0]] : []
        KM.KrystalPanelPopupWindow {}
    }

    // One flat overlay titlebar per foreign window. Instantiator keeps the
    // PanelWindow instances alive while their ListModel rows update.
    Instantiator {
        model: KM.WindowModel.windows
        delegate: KM.ForeignTitleBar {
            windowId: model.winId
            windowTitle: model.winTitle
            windowAppId: model.winAppId
            windowX: model.winX
            windowY: model.winY
            windowWidth: model.winWidth
            windowHeight: model.winHeight
            windowMaximized: model.winMaximized
            windowMinimized: model.winMinimized
            windowFullscreen: model.winFullscreen
            windowActive: model.winActive
            windowKind: model.winKind
        }
    }
}
