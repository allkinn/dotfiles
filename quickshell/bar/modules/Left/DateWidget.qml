import QtQuick
import Quickshell

import "../../core"

Rectangle {
    implicitWidth: dateCol.implicitWidth + 22
    implicitHeight: 30
    radius: Theme.buttonRadius
    color: Theme.glass ? Theme.withAlpha(Theme.bgPanelHover, 0.56) : Qt.rgba(0, 0, 0, 0.2)
    border.width: 1
    border.color: Theme.glass ? Theme.glassBorder : Theme.withAlpha(Theme.gold, 0.2)

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Column {
        id: dateCol
        anchors.centerIn: parent
        spacing: -2

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "ddd").toUpperCase()
            color: Theme.animeNight ? Theme.textMain : "#ffffff"
            font.family: Theme.animeNight ? "Noto Sans" : Theme.fontFamily
            font.pixelSize: Theme.animeNight ? 11 : 10
            font.bold: true
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDateTime(clock.date, "dd MMM")
            color: Theme.textSecondary
            font.family: Theme.animeNight ? "Noto Sans" : Theme.fontFamily
            font.pixelSize: Theme.animeNight ? 11 : 9
        }
    }
}
