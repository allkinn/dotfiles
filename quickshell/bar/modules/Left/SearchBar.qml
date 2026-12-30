import QtQuick
import QtQuick.Layouts
import Quickshell.Io

import "../../core"
import ".." as Modules

// Visually a search bar (matches the original mockup), functionally just a
// button that spawns the user's own rofi setup. No app filtering happens
// here — rofi already owns that job, and owns it better than a from-scratch
// QML reimplementation would.
Rectangle {
    id: trigger
    implicitHeight: 30
    radius: Theme.buttonRadius
    color: Theme.glass ? Theme.withAlpha(Theme.bgPanelHover, 0.56) : Qt.rgba(0, 0, 0, 0.25)
    border.width: 1
    border.color: Theme.glass ? Theme.glassBorder : Theme.withAlpha(Theme.gold, 0.25)

    Behavior on border.color { ColorAnimation { duration: 120 } }

    Process {
        id: rofiProc
        command: ["rofi", "-show", "drun"]
    }

    Modules.NightHover {}
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 6

        Text {
            text: "\uea6d"
            font.family: Theme.iconFontFamily
            font.pixelSize: 11
            color: Theme.textSecondary
        }

        Text {
            Layout.fillWidth: true
            text: "LAUNCH"
            visible: trigger.width > 70
            color: Theme.textMuted
            font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            elide: Text.ElideRight
        }
    }

    MouseArea {
        cursorShape: Qt.PointingHandCursor
        id: mouseArea
        anchors.fill: parent
        onClicked: rofiProc.running = true
    }
}
