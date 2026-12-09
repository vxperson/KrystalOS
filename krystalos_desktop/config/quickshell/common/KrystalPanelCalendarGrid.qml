// SPDX-License-Identifier: GPL-2.0-only
// Copyright (C) 2026 vxperson and mohamadaltailouny-ux
//
// Month grid for the panel calendar, styled after cyan1de: Monday-first cells,
// an accent today marker, hover scaling, and the shared panel motion language.
import QtQuick
import qs.common as KM

Column {
    id: root

    property date viewMonth: new Date()
    property date now: new Date()

    readonly property int viewYear: root.viewMonth.getFullYear()
    readonly property int viewMonthIndex: root.viewMonth.getMonth()
    readonly property int daysInMonth: new Date(viewYear, viewMonthIndex + 1, 0).getDate()
    readonly property int firstDayOffset: (new Date(viewYear, viewMonthIndex, 1).getDay() + 6) % 7
    readonly property var monthNames: [
        "January", "February", "March", "April", "May", "June",
        "July", "August", "September", "October", "November", "December"
    ]

    width: 306
    spacing: 10

    function shiftMonth(delta) {
        root.viewMonth = new Date(root.viewYear, root.viewMonthIndex + delta, 1);
    }

    function resetMonth() {
        root.viewMonth = new Date(root.now.getFullYear(), root.now.getMonth(), 1);
    }

    Item {
        width: parent.width
        height: 30

        Text {
            anchors {
                left: parent.left
                verticalCenter: parent.verticalCenter
            }
            text: root.monthNames[root.viewMonthIndex] + " " + root.viewYear
            color: KM.KrystalPanelTheme.text
            font.pixelSize: 13
            font.weight: Font.DemiBold
        }

        Row {
            anchors {
                right: parent.right
                verticalCenter: parent.verticalCenter
            }
            spacing: 2

            Rectangle {
                width: 48
                height: 26
                radius: KM.KrystalPanelTheme.controlRadius
                color: todayMouse.containsMouse
                    ? KM.KrystalPanelTheme.hover : KM.KrystalPanelTheme.pill
                border {
                    width: 1
                    color: KM.KrystalPanelTheme.pillBorder
                }
                Text {
                    anchors.centerIn: parent
                    text: "Today"
                    color: KM.KrystalPanelTheme.subtext
                    font.pixelSize: 10
                }
                MouseArea {
                    id: todayMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.resetMonth()
                }
            }

            Item {
                width: 28
                height: 28

                Rectangle {
                    anchors.fill: parent
                    radius: KM.KrystalPanelTheme.controlRadius
                    color: prevMouse.containsMouse
                        ? KM.KrystalPanelTheme.hover : "transparent"
                    Behavior on color {
                        ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: "‹"
                    color: KM.KrystalPanelTheme.subtext
                    font.pixelSize: 17
                }
                MouseArea {
                    id: prevMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shiftMonth(-1)
                }
            }

            Item {
                width: 28
                height: 28

                Rectangle {
                    anchors.fill: parent
                    radius: KM.KrystalPanelTheme.controlRadius
                    color: nextMouse.containsMouse
                        ? KM.KrystalPanelTheme.hover : "transparent"
                    Behavior on color {
                        ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
                    }
                }
                Text {
                    anchors.centerIn: parent
                    text: "›"
                    color: KM.KrystalPanelTheme.subtext
                    font.pixelSize: 17
                }
                MouseArea {
                    id: nextMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.shiftMonth(1)
                }
            }
        }
    }

    Row {
        spacing: 2

        Repeater {
            model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

            Text {
                required property string modelData
                width: 42
                horizontalAlignment: Text.AlignHCenter
                text: modelData
                color: KM.KrystalPanelTheme.dim
                font.pixelSize: 10
                font.weight: Font.DemiBold
            }
        }
    }

    Grid {
        columns: 7
        spacing: 2

        Repeater {
            model: 42

            Item {
                id: dayCell
                required property int index

                readonly property int day: index - root.firstDayOffset + 1
                readonly property bool inMonth: day >= 1 && day <= root.daysInMonth
                readonly property bool isToday: inMonth
                    && day === root.now.getDate()
                    && root.viewMonthIndex === root.now.getMonth()
                    && root.viewYear === root.now.getFullYear()

                width: 42
                height: 34

                Rectangle {
                    anchors.centerIn: parent
                    width: 34
                    height: 28
                    radius: KM.KrystalPanelTheme.controlRadius
                    color: dayCell.isToday
                        ? KM.KrystalPanelTheme.active
                        : (dayMouse.containsMouse ? KM.KrystalPanelTheme.hover : "transparent")
                    border {
                        width: dayCell.isToday ? 1 : 0
                        color: KM.KrystalPanelTheme.accent
                    }
                    scale: dayCell.isToday ? 1.06
                        : (dayMouse.containsMouse ? 1.03 : 1)

                    Behavior on color {
                        ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
                    }
                    Behavior on border.width {
                        NumberAnimation { duration: KM.KrystalPanelTheme.motionFast }
                    }
                    Behavior on scale {
                        NumberAnimation {
                            duration: KM.KrystalPanelTheme.motionFast
                            easing.type: Easing.OutCubic
                        }
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: dayCell.inMonth
                    text: dayCell.day
                    color: dayCell.isToday
                        ? KM.KrystalPanelTheme.accent
                        : (dayMouse.containsMouse
                            ? KM.KrystalPanelTheme.accentSoft
                            : KM.KrystalPanelTheme.text)
                    font.pixelSize: 12

                    Behavior on color {
                        ColorAnimation { duration: KM.KrystalPanelTheme.motionFast }
                    }
                }

                MouseArea {
                    id: dayMouse
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    hoverEnabled: dayCell.inMonth
                    cursorShape: dayCell.inMonth
                        ? Qt.PointingHandCursor : Qt.ArrowCursor
                }
            }
        }
    }
}
