import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

import "../../core"
import "../shared"

CyberBox {
    id: root
    Layout.fillWidth: true
    Layout.preferredHeight: 146

    // ================= SETTINGS =================
    property int bars: 50                  // jumlah bar
    property int framerate: 60
    property string inputMethod: "pulse"   // "pulse" (PipeWire via pipewire-pulse) atau "pipewire"
    property string inputSource: "bluez_output.41_42_66_95_A7_0E.1.monitor"
    property int noiseReduction: 77        // makin besar makin halus/lambat

    // ================= STATE =================
    property var levels: []                // 0..100 per bar
    property bool missing: false           // cava belum ter-install

    // Config ditulis ke file tetap di /tmp (ditimpa tiap jalan, nggak numpuk),
    // output mentah ASCII "10;20;30;...;" satu baris per frame.
    readonly property string cavaScript: [
        "CFG=/tmp/quickshell-lock-cava.conf",
        "cat > \"$CFG\" <<EOF",
        "[general]",
        "bars = " + root.bars,
        "framerate = " + root.framerate,
        "[input]",
        "method = " + root.inputMethod,
        "source = " + root.inputSource,
        "[output]",
        "method = raw",
        "raw_target = /dev/stdout",
        "data_format = ascii",
        "ascii_max_range = 100",
        "bar_delimiter = 59",
        "frame_delimiter = 10",
        "[smoothing]",
        "noise_reduction = " + root.noiseReduction,
        "EOF",
        "exec cava -p \"$CFG\""
    ].join("\n")

    Process {
        id: cava
        running: true
        command: ["sh", "-c", root.cavaScript]

        stdout: SplitParser {
            onRead: data => {
                let parts = data.split(";");
                let out = [];
                for (let i = 0; i < parts.length; i++) {
                    if (parts[i] === "") continue;
                    out.push(parseInt(parts[i]) || 0);
                }
                if (out.length > 0) root.levels = out;
            }
        }

        onExited: (exitCode, exitStatus) => {
            root.levels = [];
            if (exitCode === 127) root.missing = true;   // command not found
            else restartTimer.start();
        }
    }

    // Kalau cava mati sendiri (mis. audio server restart), coba lagi
    Timer {
        id: restartTimer
        interval: 2000
        onTriggered: cava.running = true
    }

    // ================= UI =================
    ColumnLayout {
        anchors.fill: parent
        spacing: 10

        PanelHeader {
            glyph: 0xF0EA2
            title: "CAVA"

            Rectangle {
                visible: !Theme.glass
                Layout.preferredWidth: 14
                Layout.preferredHeight: 2
                color: Theme.cyan
            }
        }

        Item {
            id: area
            Layout.fillWidth: true
            Layout.fillHeight: true

            readonly property real gap: 4
            readonly property real barW: (width - gap * (root.bars - 1)) / root.bars

            Repeater {
                model: root.bars

                Rectangle {
                    required property int index

                    readonly property real level: (root.levels[index] || 0) / 100

                    x: index * (area.barW + area.gap)
                    width: area.barW
                    height: Math.max(2, level * area.height)
                    anchors.bottom: parent.bottom
                    radius: Theme.glass ? width / 2 : 1

                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Theme.cyanGlow }
                        GradientStop { position: 1.0; color: Theme.animeNight ? Theme.accent : Theme.glass ? "#ab99eb" : Theme.cyan }
                    }
                    opacity: level > 0.02 ? 1.0 : 0.35

                    Behavior on height { NumberAnimation { duration: 70; easing.type: Easing.OutQuad } }
                }
            }

            Text {
                anchors.centerIn: parent
                visible: root.missing
                text: "cava not installed  (sudo pacman -S cava)"
                font.family: Theme.fontPrimary
                font.pixelSize: Theme.fontSmall
                color: Theme.statusWarn
            }
        }
    }
}
