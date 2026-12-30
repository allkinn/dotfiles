import QtQuick
import QtQuick.Controls
import Quickshell

import ".." as Modules
import "../../core"

Rectangle {
    id: root
    property var panelWindow: null
    property bool calendarOpen: false

    implicitWidth: clockCol.implicitWidth + 16
    implicitHeight: 35
    radius: Theme.buttonRadius
    color: Theme.glass ? Theme.withAlpha(Theme.bgPanelHover, 0.56) : Qt.rgba(0, 0, 0, 0.2)
    border.width: 0

    Modules.NightHover { accentLine: true }
    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.calendarOpen = !root.calendarOpen
    }

    PopupWindow {
        id: calendar
        anchor.window: root.panelWindow
        anchor.rect.x: root.panelWindow ? Math.max(0, root.panelWindow.width - implicitWidth - Theme.barMargin + 1) : 0
        anchor.rect.y: root.panelWindow ? root.panelWindow.height : 0
        implicitWidth: 320
        implicitHeight: content.implicitHeight + 36
        color: "transparent"
        grabFocus: true
        visible: root.calendarOpen
        onVisibleChanged: {
            if (visible)
                content.month = clock.date
            else
                root.calendarOpen = false
        }

        Modules.CyberBox {
            anchors.fill: parent
            anchors.margins: 1
            cutSize: 14
            accentLen: 30
            contentMargin: 17

            Column {
                id: content
                property date month: clock.date
                readonly property var calendarLocale: Qt.locale("id_ID")
                anchors.centerIn: parent
                width: parent.width
                spacing: 8

                Item {
                    width: content.width
                    height: 34
                    Row {
                        anchors.centerIn: parent
                        spacing: 9
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "\uf073"
                            color: Theme.cyan
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 16
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: content.month.toLocaleDateString(content.calendarLocale, "MMMM yyyy")
                            color: Theme.cyanGlow
                            font.family: Theme.fontFamily
                            font.pixelSize: 14
                            font.bold: true
                            font.letterSpacing: 1
                        }
                    }
                    Repeater {
                        model: [-1, 1]
                        delegate: Item {
                            required property int modelData
                            width: 34
                            height: 34
                            x: modelData < 0 ? 0 : content.width - width
                            Modules.CyberBox {
                                anchors.fill: parent
                                anchors.margins: 1
                                cutSize: 6
                                accentLen: 6
                                borderColor: arrow.containsMouse ? Theme.cyan : Theme.borderDark
                                bgColor: arrow.containsMouse ? Theme.bgPanelHover : Theme.cyanDim
                            }
                            Text {
                                anchors.centerIn: parent
                                text: parent.modelData < 0 ? "‹" : "›"
                                color: Theme.cyan
                                font.pixelSize: 22
                            }
                            MouseArea {
                                id: arrow
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: content.month = new Date(content.month.getFullYear(),
                                                                    content.month.getMonth() + parent.modelData, 1)
                            }
                        }
                    }
                }

                Rectangle {
                    width: content.width
                    height: 1
                    color: Theme.borderDark
                }

                DayOfWeekRow {
                    width: content.width
                    height: 18
                    locale: content.calendarLocale
                    spacing: 0
                    delegate: Text {
                        required property string shortName
                        width: content.width / 7
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                        text: shortName.toUpperCase()
                        color: Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSmall
                        font.bold: true
                    }
                }

                MonthGrid {
                    id: grid
                    width: content.width
                    height: 6 * 32
                    locale: content.calendarLocale
                    month: content.month.getMonth()
                    year: content.month.getFullYear()
                    spacing: 0
                    delegate: Item {
                        required property var model
                        readonly property bool today: model.day === clock.date.getDate()
                                                     && model.month === clock.date.getMonth()
                                                     && model.year === clock.date.getFullYear()
                        width: content.width / 7
                        height: 32
                        opacity: model.month === grid.month ? 1 : 0.35
                        Modules.CyberBox {
                            visible: parent.today
                            anchors.fill: parent
                            anchors.margins: 2
                            cutSize: 6
                            accentLen: 8
                            bgColor: Theme.cyanDim
                            borderColor: Theme.cyan
                            accentColor: Theme.cyanGlow
                        }
                        Text {
                            anchors.centerIn: parent
                            text: parent.model.day
                            color: parent.today ? Theme.cyanGlow : Theme.textMain
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontBase
                            font.bold: parent.today
                        }
                    }
                }
            }
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        id: clockCol
        anchors.centerIn: parent
        spacing: Theme.animeNight ? -1 : 2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "hh:mm")
            color: Theme.animeNight ? Theme.accent : Theme.cyanGlow
            font.family: Theme.animeNight ? Theme.fontPrimary : Theme.glass ? "Noto Sans" : "DSEG7 Classic"
            font.pixelSize: 14
            font.weight: Theme.glass ? Font.DemiBold : Font.Normal
            font.letterSpacing: 0.4
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "dd MMM yyyy")
            color: Theme.textSecondary
            font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
            font.pixelSize: Theme.animeNight ? 11 : 10
        }
    }
}
