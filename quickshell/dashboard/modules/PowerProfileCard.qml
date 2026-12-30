import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"
import "../services"

SectionCard {
    id: root
    title: "Power Profile"

    property int percent: 0
    property string batteryState: "-"
    property string profile: "unknown"

    function refresh() {
        powerProc.running = true;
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
        interval: 5000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: powerProc
        command: [
            "bash",
            "-lc",
            "bat=$(upower -e 2>/dev/null | grep BAT | head -n1); if [ -n \"$bat\" ]; then info=$(upower -i \"$bat\" 2>/dev/null | awk '/percentage/ {gsub(/%/,\"\",$2); p=$2} /state/ {s=$2} END {print p \"|\" s}'); else info='0|unknown'; fi; profile=$(powerprofilesctl get 2>/dev/null || echo unknown); printf \"%s|%s\\n\" \"$info\" \"$profile\""
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split("|");
                const n = parseInt(parts[0]);
                root.percent = isNaN(n) ? 0 : n;
                root.batteryState = parts[1] || "-";
                root.profile = parts[2] || "unknown";
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 5

        Text {
            text: root.percent + "% • " + root.batteryState
            color: Theme.fg
            font.pixelSize: 15
            font.bold: true
        }

        Text {
            text: "Current profile: " + root.profile
            color: root.profile === "performance" ? Theme.danger : Theme.sub
            font.pixelSize: 12
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        PillButton {
            label: "Saver"
            bgColor: root.profile === "power-saver" ? Theme.accent : Theme.card2
            fgColor: root.profile === "power-saver" ? Theme.darkText : Theme.fg
            onClicked: CommandRunner.run("powerprofilesctl set power-saver")
        }

        PillButton {
            label: "Balanced"
            bgColor: root.profile === "balanced" ? Theme.accent : Theme.card2
            fgColor: root.profile === "balanced" ? Theme.darkText : Theme.fg
            onClicked: CommandRunner.run("powerprofilesctl set balanced")
        }

        PillButton {
            label: "Performance"
            bgColor: root.profile === "performance" ? Theme.danger : Theme.card2
            fgColor: root.profile === "performance" ? Theme.darkText : Theme.fg
            onClicked: CommandRunner.run("powerprofilesctl set performance")
        }
    }
}
