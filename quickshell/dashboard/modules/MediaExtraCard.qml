import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"
import "../services"

SectionCard {
    id: root
    title: "Media Tools"

    property string status: "Stopped"
    property string player: "No player"
    property string titleText: "Nothing playing"
    property string artist: ""

    function refresh() {
        mediaProc.running = true;
        statusProc.running = true;
    }

    Connections {
        target: CommandRunner
        function onCommandExecuted() {
            refreshDelay.restart();
        }
    }

    Timer {
        id: refreshDelay
        interval: 700
        repeat: false
        onTriggered: root.refresh()
    }

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: statusProc
        command: ["sh", "-c", "playerctl status 2>/dev/null || echo Stopped"]
        stdout: StdioCollector {
            onStreamFinished: root.status = this.text.trim()
        }
    }

    Process {
        id: mediaProc
        command: ["sh", "-c", "playerctl metadata --format '{{playerName}}|{{artist}}|{{title}}' 2>/dev/null || echo 'No player||Nothing playing'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split("|");
                root.player = parts[0] || "No player";
                root.artist = parts[1] || "";
                root.titleText = parts[2] || "Nothing playing";
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 5

        Text {
            Layout.fillWidth: true
            text: root.titleText
            color: Theme.fg
            font.pixelSize: 15
            font.bold: true
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: root.player + " • " + root.status + (root.artist.length > 0 ? " • " + root.artist : "")
            color: root.status === "Playing" ? Theme.accent : Theme.sub
            font.pixelSize: 12
            elide: Text.ElideRight
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        PillButton {
            label: "CAVA"
            onClicked: CommandRunner.run("/home/allkinn/.config/quickshell/dashboard/scripts/open-cava")
        }

        PillButton {
            label: "pavu"
            onClicked: CommandRunner.run("pavucontrol")
        }

        PillButton {
            label: root.status === "Playing" ? "Pause" : "Play"
            bgColor: root.status === "Playing" ? Theme.accent : Theme.card2
            fgColor: root.status === "Playing" ? Theme.darkText : Theme.fg
            onClicked: CommandRunner.run("playerctl play-pause")
        }

        PillButton {
            label: "Next"
            onClicked: CommandRunner.run("playerctl next")
        }
    }
}
