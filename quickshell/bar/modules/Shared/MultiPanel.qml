import QtQuick
import Quickshell
import Quickshell.Io
import "../../core"
import ".." as Modules

Item {
    id: panel
    signal closeRequested()
    property var stats: null
    property bool failed: false
    readonly property color accent: Theme.glass ? Theme.accent : Theme.cyan
    readonly property color divider: Theme.glass ? Theme.withAlpha(Theme.textMain, 0.16) : Theme.borderDark
    Modules.CyberBox {
        anchors.fill: parent
        anchors.margins: 1
        cutSize: 14
        accentLen: 30
    }
    function rate(bytes) {
        if (bytes >= 1048576) return (bytes / 1048576).toFixed(2) + " MiB/s"
        if (bytes >= 1024) return (bytes / 1024).toFixed(1) + " KiB/s"
        return Math.round(bytes) + " B/s"
    }

    Process {
        command: ["python3", "-u", Quickshell.shellPath("metrics.py")]
        running: true
        stdout: SplitParser {
            onRead: line => panel.stats = JSON.parse(line)
        }
        onExited: panel.failed = true
    }

    component Label: Text {
        font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
        font.pixelSize: 12
        color: Theme.textSecondary
    }

    Column {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 11
        Item {
            width: parent.width
            height: 25
            Row {
                anchors.verticalCenter: parent.verticalCenter
                spacing: 12
                Label { text: "\uf080"; font.family: Theme.iconFontFamily; font.pixelSize: 18; color: panel.accent }
                Label {
                    text: Theme.glass ? "System monitor" : "SYSTEM MONITOR"
                    font.letterSpacing: Theme.glass ? 0 : 2
                    font.pixelSize: Theme.glass ? 15 : 13
                    font.bold: Theme.glass
                    color: Theme.glass ? Theme.textMain : Theme.cyan
                }
            }
            Label {
                anchors.right: closeButton.left
                anchors.rightMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                text: panel.failed ? "OFFLINE" : "LIVE"
                font.pixelSize: 11
                color: panel.failed ? Theme.danger : Theme.statusGood
            }
            Item {
                id: closeButton
                anchors.right: parent.right
                width: 30
                height: 25
                Modules.CyberBox {
                    anchors.fill: parent
                    anchors.margins: 1
                    cutSize: 6
                    accentLen: 6
                    bgColor: Theme.glass ? Theme.withAlpha(Theme.bgBase, 0.32) : Theme.cyanDim
                    borderColor: Theme.glass ? Theme.glassBorder : Theme.borderDark
                }
                Label { anchors.centerIn: parent; text: "×"; color: Theme.glass ? Theme.textMain : Theme.cyan; font.pixelSize: Theme.glass ? 16 : 12 }
                MouseArea {
                    cursorShape: Qt.PointingHandCursor
                    anchors.fill: parent
                    onClicked: panel.closeRequested()
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: panel.divider }
        Repeater {
            model: ["cpu", "ram", "disk"]
            delegate: Item {
                required property string modelData
                width: parent.width
                height: 38
                readonly property int usage: panel.stats ? panel.stats[modelData] : 0
                readonly property color accent: usage >= 95 ? Theme.danger : usage >= 85 ? Theme.warning : panel.accent
                Label {
                    text: modelData === "disk" ? (Theme.glass ? "Disk  /" : "DISK  /") : modelData.toUpperCase()
                    color: Theme.textMain
                    font.bold: true
                }
                Label {
                    anchors.right: parent.right
                    anchors.rightMargin: 53
                    text: !panel.stats ? "" : modelData === "ram" ? panel.stats.memory : modelData === "disk" ? panel.stats.free : ""
                }
                Label {
                    anchors.right: parent.right
                    text: panel.stats ? usage + "%" : "—"
                    color: accent
                    font.bold: true
                }
                Rectangle {
                    width: parent.width
                    height: 6
                    y: 25
                    radius: Theme.glass ? height / 2 : 0
                    color: panel.divider
                    Rectangle {
                        height: parent.height
                        width: parent.width * usage / 100
                        radius: parent.radius
                        color: accent
                        Behavior on width { NumberAnimation { duration: 180 } }
                    }
                    Repeater {
                        model: Theme.glass ? 0 : 29
                        Rectangle {
                            required property int index
                            x: Math.round((index + 1) * parent.width / 30)
                            width: 2
                            height: parent.height
                            color: Theme.bgPanel
                        }
                    }
                }
            }
        }
        Rectangle { width: parent.width; height: 1; color: panel.divider }
        Repeater {
            model: ["down", "up", "uptime"]
            delegate: Item {
                required property string modelData
                width: parent.width
                height: 24
                Label {
                    text: Theme.glass ? ({down: "↓  Download", up: "↑  Upload", uptime: "Uptime"})[modelData]
                                      : modelData === "down" ? "↓  DOWNLOAD" : modelData === "up" ? "↑  UPLOAD" : "   UPTIME"
                }
                Label {
                    anchors.right: parent.right
                    text: !panel.stats ? "—" : modelData === "uptime" ? panel.stats.uptime : panel.rate(panel.stats[modelData])
                    color: modelData === "down" ? Theme.statusGood : modelData === "up" ? panel.accent : Theme.textMain
                }
            }
        }
    }
}
