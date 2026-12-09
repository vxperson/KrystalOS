// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode entrypoint: KWin compositor, liquid glass enabled.
import Quickshell
import Quickshell.Io
import QtQuick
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

    // Global KWin shortcuts (Meta, double Meta, Meta+S) arrive as OFKEY lines
    // in the bridge log. Keep this outside WindowModel so Normal Mode still
    // reacts when KWin draws every titlebar itself.
    KM.KrystalShortcutWatcher {}

    // Background first, then the card above it. No panels, dock or launchers.
    Variants {
        model: Quickshell.screens
        KM.WallpaperWindow {}
    }

    Variants {
        model: Quickshell.screens
        KM.GlassHelloCardWindow {}
    }

    // Krystal Terminal is a native KrystalOS app: its whole surface is blurred by KWin,
    // not just a glass strip on top of a foreign window.
    Variants {
        model: Quickshell.screens
        KM.GlassKrystalTerminalWindow {}
    }

    // Krystal Files is the native file explorer. Its blur region covers the whole
    // browsing surface, matching Krystal Terminal's glass treatment.
    Variants {
        model: Quickshell.screens
        KM.GlassKrystalFilesWindow {}
    }

    // Krystal Calculator is another native KrystalOS app, so it gets the same
    // KWin-managed toplevel and whole-surface backdrop blur.
    Variants {
        model: Quickshell.screens
        KM.GlassKrystalCalculatorWindow {}
    }

    // Krystal Settings is a native app like the other KrystalOS windows.
    Variants {
        model: Quickshell.screens
        KM.GlassKrystalSettingsWindow {}
    }

    // Krystal Viewer opens in KWin-managed windows on demand. Krystal Files adds a
    // session here for supported text, image and media files.
    Instantiator {
        model: KM.Viewer.sessions
        delegate: KM.GlassKrystalViewerWindow {}
    }

    // Overlays first, dock last: the dock stays above the scrim so switching
    // menus works, while each panel still sits above ordinary windows. The
    // transparent catcher sits below the flyouts and dock so outside clicks
    // close Start/Search without dimming the desktop.
    Variants {
        model: Quickshell.screens
        KM.KrystalFlyoutCatcherWindow {}
    }

    Variants {
        model: Quickshell.screens
        KM.GlassKrystalLauncherWindow {}
    }

    Variants {
        model: Quickshell.screens
        KM.GlassKrystalDashboardWindow {}
    }

    Variants {
        model: Quickshell.screens
        KM.GlassKrystalDockWindow {}
    }

    // The top panel is a single primary-screen bar; its popups are separate
    // windows so they can slide in without resizing the bar.
    Variants {
        model: Quickshell.screens.length > 0 ? [Quickshell.screens[0]] : []
        KM.KrystalPanelWindow {}
    }

    Variants {
        model: Quickshell.screens.length > 0 ? [Quickshell.screens[0]] : []
        KM.KrystalPanelPopupWindow {}
    }

    // KWin's native decoration draws the titlebar in normal mode. Keep this
    // overlay path only as a fallback for configurations without it.
    Loader {
        active: !KM.Environment.nativeTitlebars
        sourceComponent: Component {
            Instantiator {
                model: KM.WindowModel.windows
                delegate: KM.GlassForeignTitleBar {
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
    }
}
