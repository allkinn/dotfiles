import QtQuick
import Quickshell
import Quickshell.Io
import "../../core"
import ".." as Modules

Rectangle {
    id: archBtn
    property bool settingsOpen: false
    implicitWidth: 30
    implicitHeight: 30
    radius: Theme.buttonRadius
    color: Theme.glass ? Theme.withAlpha(Theme.accent, settingsOpen ? 0.42 : 0.22)
                       : Theme.withAlpha(Theme.gold, settingsOpen ? 0.18 : 0.05)
    border.width: 1
    border.color: Theme.glass ? Theme.glassBorder : Theme.gold

    Behavior on color { ColorAnimation { duration: 120 } }
    Behavior on border.color { ColorAnimation { duration: 120 } }

    Modules.NightHover { accentLine: true }
    Text {
        anchors.centerIn: parent
        text: archBtn.settingsOpen ? "\uf013" : "\uf303"
        font.family: Theme.iconFontFamily
        font.pixelSize: 15
        color: Theme.animeNight ? Theme.accent : archBtn.settingsOpen ? Theme.cyanGlow : "#ffffff"
    }

    FileView {
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-settings.state"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: archBtn.settingsOpen = text().trim() === "open"
        onLoadFailed: archBtn.settingsOpen = false
    }

    Process {
        id: settingsProc
        command: [Quickshell.env("HOME") + "/.config/quickshell/dashboard/scripts/toggle", "settings"]
    }

    MouseArea {
        cursorShape: Qt.PointingHandCursor
        id: mouseArea
        anchors.fill: parent
        onClicked: settingsProc.running = true
    }
}
