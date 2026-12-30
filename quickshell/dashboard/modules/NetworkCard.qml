import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import "../components"
import "../services"

SectionCard {
    id: root
    title: "Network"

    property string wifiRadio: "unknown"
    property string device: "-"
    property string state: "-"
    property string connection: "-"
    property string ssid: "-"
    property string signal: "-"
    property string ipaddr: "-"

    function refresh() {
        networkProc.running = true;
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
        id: networkProc
        command: [
            "bash",
            "-lc",
            "wifi=$(nmcli -t -f WIFI general 2>/dev/null | head -n1); line=$(nmcli -t -f DEVICE,TYPE,STATE,CONNECTION device 2>/dev/null | awk -F: '$2==\"wifi\"{print $1 \"|\" $3 \"|\" $4; exit}'); dev=$(printf \"%s\" \"$line\" | cut -d'|' -f1); state=$(printf \"%s\" \"$line\" | cut -d'|' -f2); conn=$(printf \"%s\" \"$line\" | cut -d'|' -f3); current=$(nmcli -t -f active,ssid,signal device wifi 2>/dev/null | awk -F: '$1==\"yes\"{print $2 \"|\" $3; exit}'); ssid=$(printf \"%s\" \"$current\" | cut -d'|' -f1); signal=$(printf \"%s\" \"$current\" | cut -d'|' -f2); ipaddr='-'; if [ -n \"$dev\" ]; then ipaddr=$(ip -4 -o addr show \"$dev\" 2>/dev/null | awk '{print $4}' | head -n1); fi; printf \"%s|%s|%s|%s|%s|%s|%s\\n\" \"${wifi:-unknown}\" \"${dev:--}\" \"${state:--}\" \"${conn:--}\" \"${ssid:--}\" \"${signal:--}\" \"${ipaddr:--}\""
        ]

        stdout: StdioCollector {
            onStreamFinished: {
                const parts = this.text.trim().split("|");
                root.wifiRadio = parts[0] || "unknown";
                root.device = parts[1] || "-";
                root.state = parts[2] || "-";
                root.connection = parts[3] || "-";
                root.ssid = parts[4] || "-";
                root.signal = parts[5] || "-";
                root.ipaddr = parts[6] || "-";
            }
        }
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 5

        Text {
            Layout.fillWidth: true
            text: root.ssid !== "-" ? root.ssid : root.connection
            color: Theme.fg
            font.pixelSize: 15
            font.bold: true
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: "WiFi: " + root.wifiRadio + " • " + root.device + " • Signal: " + root.signal + "%"
            color: Theme.sub
            font.pixelSize: 12
            elide: Text.ElideRight
        }

        Text {
            Layout.fillWidth: true
            text: "IP: " + root.ipaddr
            color: Theme.sub
            font.pixelSize: 12
            elide: Text.ElideRight
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 10

        PillButton {
            label: root.wifiRadio === "enabled" ? "WiFi Off" : "WiFi On"
            onClicked: CommandRunner.run(root.wifiRadio === "enabled" ? "nmcli radio wifi off" : "nmcli radio wifi on")
        }

        PillButton {
            label: "nmtui"
            onClicked: CommandRunner.run("kitty -e nmtui || foot -e nmtui || alacritty -e nmtui")
        }

        PillButton {
            label: "Editor"
            onClicked: CommandRunner.run("nm-connection-editor")
        }

        PillButton {
            label: "Refresh"
            onClicked: root.refresh()
        }
    }
}
