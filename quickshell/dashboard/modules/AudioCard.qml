import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import "../components"
import "../services"

SectionCard {
    id: root
    title: "Audio"

    property int volume: 0
    property bool muted: false

    function refresh() {
        volProc.running = true;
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
        id: volProc
        command: ["sh", "-c", "wpctl get-volume @DEFAULT_AUDIO_SINK@ 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = this.text.trim();
                const match = out.match(/([0-9]+\.[0-9]+)/);
                root.volume = match ? Math.round(parseFloat(match[1]) * 100) : 0;
                root.muted = out.includes("MUTED");
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Text {
            text: root.muted ? "󰝟" : ""
            color: Theme.accent
            font.pixelSize: 24
        }

        Slider {
            Layout.fillWidth: true
            from: 0
            to: 100
            value: root.volume
            onMoved: CommandRunner.run("wpctl set-volume @DEFAULT_AUDIO_SINK@ " + Math.round(value) + "%")
        }

        Text {
            text: root.muted ? "Muted" : root.volume + "%"
            color: Theme.fg
            font.pixelSize: 13
            Layout.preferredWidth: 55
            horizontalAlignment: Text.AlignRight
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        PillButton {
            label: root.muted ? "Unmute" : "Mute"
            onClicked: CommandRunner.run("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle")
        }

        PillButton {
            label: "-5%"
            onClicked: CommandRunner.run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-")
        }

        PillButton {
            label: "+5%"
            onClicked: CommandRunner.run("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%+")
        }
    }
}
