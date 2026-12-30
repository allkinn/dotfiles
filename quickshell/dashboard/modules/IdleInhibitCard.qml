import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"
import "../services"

SectionCard {
    id: root
    title: "Idle Inhibit"

    property bool active: false
    property string mediaStatus: "Stopped"

    function refresh() {
        idleProc.running = true;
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
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    Process {
        id: idleProc
        command: [
            "bash",
            "-lc",
            "active='off'; if systemd-inhibit --list 2>/dev/null | grep -q manual-idle-inhibit; then active='on'; fi; media=$(playerctl status 2>/dev/null || echo Stopped); printf \"%s|%s\\n\" \"$active\" \"$media\""
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split("|");
                root.active = parts[0] === "on";
                root.mediaStatus = parts[1] || "Stopped";
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 5

        Text {
            text: root.active ? "Manual inhibit aktif" : "Manual inhibit mati"
            color: root.active ? Theme.accent : Theme.fg
            font.pixelSize: 15
            font.bold: true
        }

        Text {
            text: "Media status: " + root.mediaStatus
            color: Theme.sub
            font.pixelSize: 12
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        PillButton {
            label: root.active ? "Disable" : "Enable"
            bgColor: root.active ? Theme.danger : Theme.accent
            fgColor: Theme.darkText
            onClicked: CommandRunner.run("/home/allkinn/.config/quickshell/dashboard/scripts/toggle-idle-inhibit")
        }

        PillButton {
            label: "List"
            onClicked: CommandRunner.run("kitty -e sh -c 'systemd-inhibit --list; read -p \"Press enter...\"'")
        }
    }
}
