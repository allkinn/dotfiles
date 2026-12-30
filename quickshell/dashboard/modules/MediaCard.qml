import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"
import "../services"

SectionCard {
    id: root
    title: "Media"

    property string mediaStatus: "Stopped"
    property string mediaPlayer: "No player"
    property string mediaTitle: "Nothing playing"
    property string mediaArtist: ""

    function refresh() {
        mediaProc.running = true;
        mediaStatusProc.running = true;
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
        id: mediaStatusProc
        command: ["sh", "-c", "playerctl status 2>/dev/null || echo Stopped"]
        stdout: StdioCollector {
            onStreamFinished: root.mediaStatus = this.text.trim()
        }
    }

    Process {
        id: mediaProc
        command: ["sh", "-c", "playerctl metadata --format '{{playerName}}|{{artist}}|{{title}}' 2>/dev/null || echo 'No player||Nothing playing'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split("|");
                root.mediaPlayer = parts[0] || "No player";
                root.mediaArtist = parts[1] || "";
                root.mediaTitle = parts[2] || "Nothing playing";
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 4

        Text {
            Layout.fillWidth: true
            text: root.mediaTitle
            color: Theme.fg
            font.pixelSize: 15
            font.bold: true
            elide: Text.ElideRight
            maximumLineCount: 1
        }

        Text {
            Layout.fillWidth: true
            text: root.mediaPlayer + (root.mediaArtist.length > 0 ? " • " + root.mediaArtist : "")
            color: Theme.sub
            font.pixelSize: 12
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        PillButton {
            label: "󰒮"
            onClicked: CommandRunner.run("playerctl previous")
        }

        PillButton {
            label: root.mediaStatus === "Playing" ? "" : ""
            big: true
            bgColor: Theme.accent
            fgColor: Theme.darkText
            onClicked: CommandRunner.run("playerctl play-pause")
        }

        PillButton {
            label: "󰒭"
            onClicked: CommandRunner.run("playerctl next")
        }

        Item {
            Layout.fillWidth: true
        }

        Text {
            text: root.mediaStatus
            color: root.mediaStatus === "Playing" ? Theme.accent : Theme.sub
            font.pixelSize: 13
        }
    }
}
