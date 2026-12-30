import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import ".." as Modules
import "../../core"

RowLayout {
    id: root
    property var panelWindow: null
    signal dashboardRequested()
    spacing: Theme.sectionSpacing

    property bool dashboardOpen: false

    Rectangle {
        id: focusTimer
        property var session: null
        property int seconds: 0
        readonly property bool resting: session?.label === "JEDA"
        readonly property color accent: resting ? Theme.statusGood : session?.muted ? Theme.cyan : Theme.statusWarn

        visible: seconds > 0
        implicitWidth: timerText.implicitWidth + 22
        implicitHeight: 30
        radius: Theme.buttonRadius
        color: Theme.cyanDim
        border.color: accent
        Modules.NightHover {}

        function refresh() {
            seconds = session ? Math.max(0, Math.ceil(session.end - Date.now() / 1000)) : 0
        }

        FileView {
            id: focusFile
            path: Quickshell.env("XDG_RUNTIME_DIR") + "/resolusi27-focus.json"
            watchChanges: true
            printErrors: false
            onFileChanged: reload()
            onLoaded: {
                try {
                    focusTimer.session = JSON.parse(text())
                } catch (error) {
                    focusTimer.session = null
                }
                focusTimer.refresh()
            }
            onLoadFailed: {
                focusTimer.session = null
                focusTimer.refresh()
            }
        }
        Timer {
            interval: 1000
            running: focusTimer.seconds > 0
            repeat: true
            onTriggered: focusTimer.refresh()
        }
        Text {
            id: timerText
            anchors.centerIn: parent
            text: (focusTimer.resting ? "JEDA" : focusTimer.session?.muted ? "FOKUS" : "TA")
                  + "  " + String(Math.floor(focusTimer.seconds / 60)).padStart(2, "0")
                  + ":" + String(focusTimer.seconds % 60).padStart(2, "0")
            color: focusTimer.accent
            font.family: Theme.animeNight ? Theme.fontPrimary : Theme.glass ? "Noto Sans" : Theme.fontFamily
            font.bold: true
            font.pixelSize: 12
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: Quickshell.execDetached(["/home/allkinn/.local/bin/resolusi27"])
        }
    }

    Rectangle {
        implicitWidth: 48
        implicitHeight: 30
        radius: Theme.buttonRadius
        border.color: root.dashboardOpen ? Theme.accent : Theme.glass ? Theme.glassBorder : Theme.borderDark
        color: Theme.glass ? Theme.withAlpha(Theme.accent, root.dashboardOpen ? 0.36 : 0.14) : Theme.cyanDim
        Modules.NightHover {}
        Text {
            anchors.centerIn: parent
            text: "\uf080  " + (root.dashboardOpen ? "\uf106" : "\uf107")
            font.family: Theme.iconFontFamily
            font.pixelSize: 14
            color: Theme.animeNight ? (root.dashboardOpen ? Theme.accent : Theme.textSecondary) : Theme.glass ? Theme.textMain : Theme.cyan
        }
        MouseArea {
            cursorShape: Qt.PointingHandCursor
            anchors.fill: parent
            onClicked: root.dashboardRequested()
        }
    }
    Modules.StatusIcons {
        panelWindow: root.panelWindow
        Layout.alignment: Qt.AlignVCenter
    }

    Modules.IdleButton {  }

    Rectangle {
        visible: Theme.animeNight
        implicitWidth: 1
        implicitHeight: 20
        color: Theme.withAlpha(Theme.textSecondary, 0.24)
    }

    Modules.ClockWidget {
        panelWindow: root.panelWindow
        Layout.alignment: Qt.AlignVCenter
    }

    Modules.PowerButton {
        Layout.alignment: Qt.AlignVCenter
    }
}
