import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell.Io
import "../components"
import "../services"

SectionCard {
    id: root
    title: "Brightness"

    property int brightness: 0

    function refresh() {
        brightProc.running = true;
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
        id: brightProc
        command: ["sh", "-c", "brightnessctl -m 2>/dev/null | awk -F, '{gsub(/%/,\"\",$4); print $4}'"]
        stdout: StdioCollector {
            onStreamFinished: {
                const n = parseInt(this.text.trim());
                root.brightness = isNaN(n) ? 0 : n;
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Text {
            text: "󰃠"
            color: Theme.accent
            font.pixelSize: 24
        }

        Slider {
            Layout.fillWidth: true
            from: 1
            to: 100
            value: root.brightness
            onMoved: CommandRunner.run("brightnessctl set " + Math.round(value) + "%")
        }

        Text {
            text: root.brightness + "%"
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
            label: "-10%"
            onClicked: CommandRunner.run("brightnessctl set 10%-")
        }

        PillButton {
            label: "+10%"
            onClicked: CommandRunner.run("brightnessctl set +10%")
        }

        PillButton {
            label: "Max"
            onClicked: CommandRunner.run("brightnessctl set 100%")
        }
    }
}
