import QtQuick
import Quickshell.Io
import "../../core"
import ".." as Modules

Rectangle {
    id: powerBtn
    implicitWidth: 35
    implicitHeight: 35
    radius: Theme.buttonRadius
    color: Theme.glass ? Theme.withAlpha(Theme.bgPanelHover, 0.56) : Qt.rgba(0, 0, 0, 0.2)
    border.width: 1
    border.color: Theme.glass ? Theme.glassBorder : Theme.withAlpha(Theme.gold, 0.2)

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    Modules.NightHover {}
    Text {
        anchors.centerIn: parent
        text: "\uf011"
        font.family: Theme.iconFontFamily
        font.pixelSize: 15
        color: Theme.textSecondary
    }

    MouseArea {
        cursorShape: Qt.PointingHandCursor
        id: mouseArea
        anchors.fill: parent
        // Swap for your preferred logout/session menu (wlogout, custom Quickshell popup, etc).
        onClicked: sessionProc.running = true
    }

    Process {
        id: sessionProc
        command: ["wlogout"]
    }
}
