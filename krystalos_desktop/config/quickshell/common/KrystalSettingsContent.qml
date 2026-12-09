// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Krystal Settings control center. The shell owns the header, search, sidebar
// highlight and page transitions; each category is a separate page file.
import QtQuick
import qs.common as KM

Rectangle {
    id: root

    property int page: 0
    property string query: ""
    property bool pageSwapping: false

    readonly property var pages: [
        { title: "Appearance", subtitle: "Wallpaper, accent, motion, liquid glass and shape",
          icon: "◐", source: "KrystalSettingsAppearancePage.qml",
          keywords: "wallpaper colour color accent opacity radius transparency" },
        { title: "Panel", subtitle: "Placement, sizes, elements and clock",
          icon: "▤", source: "KrystalSettingsPanelPage.qml",
          keywords: "bar top bottom height visibility" },
        { title: "Dock", subtitle: "Placement, icon geometry and search bar",
          icon: "▣", source: "KrystalSettingsDockPage.qml",
          keywords: "apps icons spacing hover" },
        { title: "Default apps", subtitle: "Preferred applications for common actions",
          icon: "◆", source: "KrystalSettingsDefaultAppsPage.qml",
          keywords: "browser terminal files editor" },
        { title: "Calendar & clock", subtitle: "Formats, size and popup content",
          icon: "▦", source: "KrystalSettingsCalendarPage.qml",
          keywords: "date time media notifications" },
        { title: "Recording & screenshots", subtitle: "Capture defaults and replay buffer",
          icon: "●", source: "KrystalSettingsCapturePage.qml",
          keywords: "video screenshot replay recorder" },
        { title: "Session & power", subtitle: "User, session and power actions",
          icon: "⏻", source: "KrystalSettingsSessionPage.qml",
          keywords: "lock logout restart poweroff shutdown user" },
        { title: "Bootloader", subtitle: "Startup entries and boot menu behavior",
          icon: "◉", source: "KrystalSettingsBootloaderPage.qml",
          keywords: "boot grub timeout secure boot" },
        { title: "About", subtitle: "Session details, storage and reset",
          icon: "●", source: "KrystalSettingsAboutPage.qml",
          keywords: "version reset config" }
    ]

    readonly property var filteredPages: {
        const q = root.query.trim().toLowerCase();
        if (!q)
            return root.pages;
        return root.pages.filter(p =>
            (p.title + " " + p.subtitle + " " + p.keywords).toLowerCase()
                .includes(q));
    }

    readonly property var currentPage: root.pages[root.page] || root.pages[0]
    readonly property int navIndex: {
        for (let i = 0; i < root.filteredPages.length; i++) {
            if (root.filteredPages[i] === root.currentPage)
                return i;
        }
        return -1;
    }

    radius: 16
    color: KM.Palette.glass
        ? KM.KrystalTheme.glassColor(KM.KrystalTheme.surface,
            KM.KrystalTheme.light ? 0.90 : 0.85)
        : KM.Palette.surface
    border {
        width: 1
        color: KM.Palette.pillBorder
    }

    Shortcut {
        sequence: "Ctrl+F"
        onActivated: searchInput.forceActiveFocus()
    }

    onPageChanged: {
        root.pageSwapping = true;
        pageSwapTimer.restart();
    }

    Timer {
        id: pageSwapTimer
        interval: 90
        repeat: false
        onTriggered: root.pageSwapping = false
    }

    Column {
        anchors {
            fill: parent
            margins: 18
        }
        spacing: 12

        // Header
        Row {
            width: parent.width
            height: 42
            spacing: 10

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "⚙"
                color: KM.Palette.accent
                font.pixelSize: 22
            }

            Column {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(0, parent.width - 22 - search.width - 30)
                spacing: 1

                Text {
                    text: "Settings / " + (root.query.length > 0
                        ? "Search" : root.currentPage.title)
                    color: KM.Palette.foreground
                    font.pixelSize: 16
                    font.weight: Font.DemiBold
                    elide: Text.ElideRight
                }

                Text {
                    text: root.query.length > 0
                        ? root.filteredPages.length + " matching pages"
                        : root.currentPage.subtitle
                    color: KM.Palette.foreground
                    opacity: 0.5
                    font.pixelSize: 10
                    elide: Text.ElideRight
                }
            }

            Rectangle {
                id: search
                anchors.verticalCenter: parent.verticalCenter
                width: 260
                height: 32
                radius: 8
                color: KM.Palette.controlHover
                border {
                    width: 1
                    color: searchInput.activeFocus
                        ? KM.Palette.accent : KM.Palette.pillBorder
                }

                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 9
                        verticalCenter: parent.verticalCenter
                    }
                    text: "⌕"
                    color: KM.Palette.foreground
                    opacity: 0.45
                    font.pixelSize: 13
                }

                TextInput {
                    id: searchInput
                    anchors {
                        left: parent.left
                        leftMargin: 28
                        right: parent.right
                        rightMargin: 9
                        verticalCenter: parent.verticalCenter
                    }
                    text: root.query
                    color: KM.Palette.foreground
                    font.pixelSize: 10
                    selectByMouse: true
                    clip: true
                    onTextEdited: root.query = text
                }

                Text {
                    anchors {
                        left: parent.left
                        leftMargin: 28
                        verticalCenter: parent.verticalCenter
                    }
                    text: "Search settings  (Ctrl+F)"
                    color: KM.Palette.foreground
                    opacity: 0.35
                    font.pixelSize: 10
                    visible: searchInput.text.length === 0
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: KM.Palette.pillBorder
        }

        // Body
        Row {
            width: parent.width
            height: Math.max(0, parent.height - 156)

            Item {
                id: sidebar
                width: 190
                height: parent.height

                Rectangle {
                    id: navHighlight
                    x: 0
                    y: root.navIndex >= 0 ? root.navIndex * 39 : 0
                    width: sidebar.width
                    height: 36
                    radius: KM.KrystalPanelTheme.controlRadius
                    color: KM.KrystalPanelTheme.active
                    visible: root.navIndex >= 0

                    Behavior on y {
                        NumberAnimation {
                            duration: KM.Metrics.animationMs
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Flickable {
                    id: navFlick
                    anchors {
                        left: parent.left
                        right: parent.right
                        top: parent.top
                    }
                    height: parent.height
                    clip: true
                    contentHeight: navColumn.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    Column {
                        id: navColumn
                        width: parent.width
                        spacing: 3

                        Repeater {
                            model: root.filteredPages

                            Rectangle {
                                id: nav
                                required property int index
                                readonly property var pageData: root.filteredPages[index]
                                readonly property bool active:
                                    root.currentPage === nav.pageData
                                width: navColumn.width
                                height: 36
                                radius: KM.KrystalPanelTheme.controlRadius
                                color: !nav.active && navMouse.containsMouse
                                    ? KM.Palette.controlHover : "transparent"

                                Row {
                                    anchors {
                                        left: parent.left
                                        leftMargin: 12
                                        verticalCenter: parent.verticalCenter
                                    }
                                    spacing: 10

                                    Text {
                                        text: nav.pageData.icon
                                        color: nav.active
                                            ? KM.Palette.accent : KM.Palette.foreground
                                        opacity: nav.active ? 1 : 0.55
                                        font.pixelSize: 15
                                    }

                                    Text {
                                        text: nav.pageData.title
                                        color: nav.active
                                            ? KM.Palette.accent : KM.Palette.foreground
                                        font.pixelSize: 11
                                        font.weight: nav.active
                                            ? Font.DemiBold : Font.Normal
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: navMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        for (let i = 0; i < root.pages.length; i++) {
                                            if (root.pages[i] === nav.pageData)
                                                root.page = i;
                                        }
                                    }
                                }
                            }
                        }

                        Text {
                            width: parent.width
                            visible: root.filteredPages.length === 0
                            text: "No matching settings"
                            color: KM.Palette.foreground
                            opacity: 0.45
                            font.pixelSize: 10
                            horizontalAlignment: Text.AlignHCenter
                            topPadding: 20
                        }
                    }
                }

            }

            Rectangle {
                width: 1
                height: parent.height
                color: KM.Palette.pillBorder
            }

            Item {
                width: parent.width - sidebar.width - 1
                height: parent.height

                Flickable {
                    id: flick
                    anchors {
                        fill: parent
                        leftMargin: 16
                        rightMargin: 4
                        topMargin: 2
                        bottomMargin: 2
                    }
                    contentWidth: width
                    contentHeight: loader.item ? loader.item.implicitHeight + 20 : 0
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Loader {
                        id: loader
                        width: flick.width
                        source: root.currentPage.source
                        opacity: root.pageSwapping ? 0 : 1
                        x: 5 * (1 - opacity)

                        Behavior on opacity {
                            NumberAnimation {
                                duration: KM.Metrics.animationMs
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            width: parent.width
            height: 1
            color: KM.Palette.pillBorder
        }

        // Footer
        Row {
            width: parent.width
            height: 28
            spacing: 8

            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Krystal Settings v" + KM.KrystalSettings.version
                color: KM.Palette.foreground
                opacity: 0.4
                font.pixelSize: 9
            }

            Item {
                width: Math.max(0, parent.width - 170 - reset.width)
                height: 1
            }

            KM.KrystalSettingsButton {
                id: reset
                anchors.verticalCenter: parent.verticalCenter
                label: "Reset"
                destructive: true
                onClicked: KM.KrystalSettings.reset()
            }
        }
    }
}
