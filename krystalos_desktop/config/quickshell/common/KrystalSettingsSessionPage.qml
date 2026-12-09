// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Session information and power actions. Every action needs a second click so
// a stray press cannot log the user out or power off the machine.
import QtQuick
import Quickshell
import qs.common as KM

KM.KrystalSettingsPage {
    id: page

    title: "Session & power"
    description: "Logged-in user, compositor and power actions."

    property string pending: ""

    readonly property string sessionId: Quickshell.env("XDG_SESSION_ID") || ""
    readonly property string userName: Quickshell.env("USER") || ""

    function run(action) {
        if (page.pending !== action) {
            page.pending = action;
            confirmTimer.restart();
            return;
        }
        page.pending = "";
        switch (action) {
        case "lock":
            Quickshell.execDetached({ command: ["loginctl", "lock-session"] });
            break;
        case "logout":
            if (page.sessionId !== "")
                Quickshell.execDetached({
                    command: ["loginctl", "terminate-session", page.sessionId]
                });
            else
                Quickshell.execDetached({
                    command: ["loginctl", "terminate-user", page.userName]
                });
            break;
        case "restart":
            Quickshell.execDetached({ command: ["systemctl", "reboot"] });
            break;
        case "poweroff":
            Quickshell.execDetached({ command: ["systemctl", "poweroff"] });
            break;
        }
    }

    Timer {
        id: confirmTimer
        interval: 4000
        repeat: false
        onTriggered: page.pending = ""
    }

    KM.KrystalSettingsSection {
        title: "Session"

        Text {
            width: parent.width
            text: "User: " + (page.userName || "unknown")
            color: KM.Palette.foreground
            font.pixelSize: 12
        }

        Text {
            width: parent.width
            text: "Mode: " + KM.Environment.mode
                + "   Compositor: " + KM.Environment.compositor
                + "   Session: " + (Quickshell.env("XDG_SESSION_TYPE") || "wayland")
            color: KM.Palette.foreground
            opacity: 0.55
            font.pixelSize: 10
        }

        Text {
            width: parent.width
            text: "KrystalOS settings are stored per user. Locking uses the session's "
                + "screen locker when one is available."
            color: KM.Palette.foreground
            opacity: 0.45
            font.pixelSize: 10
            wrapMode: Text.Wrap
        }
    }

    KM.KrystalSettingsSection {
        title: "Power"
        subtitle: "Every action asks for confirmation before it runs."

        Row {
            width: parent.width
            spacing: 8

            KM.KrystalSettingsButton {
                label: page.pending === "lock" ? "Confirm lock" : "Lock screen"
                onClicked: page.run("lock")
            }
            KM.KrystalSettingsButton {
                label: page.pending === "logout" ? "Confirm log out" : "Log out"
                onClicked: page.run("logout")
            }
            KM.KrystalSettingsButton {
                label: page.pending === "restart" ? "Confirm restart" : "Restart"
                onClicked: page.run("restart")
            }
            KM.KrystalSettingsButton {
                label: page.pending === "poweroff" ? "Confirm power off" : "Power off"
                destructive: true
                onClicked: page.run("poweroff")
            }
        }
    }
}
