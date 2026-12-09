// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Normal Mode entrypoint: KWin compositor, liquid glass enabled.
import Quickshell
import QtQuick
import QtQml
import QtQml.Models
import qs.common as OF

Scope {
    Component.onCompleted: {
        console.log(`[OpenFlow] shell ready - mode=${OF.Environment.mode}, glass=${OF.Environment.glass}`);
        console.log(`[OpenFlow] detected ${Quickshell.screens.length} screen(s)`);
    }

    // Background wallpaper
    Variants {
        model: Quickshell.screens
        OF.WallpaperWindow {}
    }

    // Hello card
    Variants {
        model: Quickshell.screens
        OF.GlassHelloCardWindow {}
    }

    // OpenFlow Liquid Glass Android Dock
    Variants {
        model: Quickshell.screens
        OF.GlassAndroidDock {}
    }

    // KWin's native decoration draws the titlebar in normal mode. Keep this
    // overlay path only as a fallback for configurations without it.
    Loader {
        active: !OF.Environment.nativeTitlebars
        sourceComponent: Component {
            Instantiator {
                model: OF.WindowModel.windows
                delegate: OF.GlassForeignTitleBar {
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
