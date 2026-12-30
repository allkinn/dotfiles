import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io

import "../../core"
import "../shared"

CyberBox {
    id: root
    Layout.fillWidth: true
    Layout.preferredHeight: 260

    // ================= STATE =================
    property int valCpu: 0
    property int valRam: 0
    property int valTempC: 0
    property int valBat: 0
    property bool valBatCharging: false

    // Riwayat sampel buat sparkline (1 sampel / 3 detik)
    readonly property int histLen: 24
    property var cpuHist: []
    property var ramHist: []
    property var tempHist: []
    property var batHist: []

    function pushHist(arr, v) {
        let a = arr.concat([v]);
        return a.length > histLen ? a.slice(a.length - histLen) : a;
    }

    // Format output: cpu|ram|tempC|bat
    readonly property string usageScript: [
        "S1=$(awk '/^cpu /{print $2+$3+$4+$5+$6+$7+$8+$9, $5+$6}' /proc/stat)",
        "sleep 0.5",
        "S2=$(awk '/^cpu /{print $2+$3+$4+$5+$6+$7+$8+$9, $5+$6}' /proc/stat)",
        "C=$(echo $S1 $S2 | awk '{dt=$3-$1; di=$4-$2; print (dt>0) ? int((dt-di)*100/dt) : 0}')",
        "R=$(free | awk '/^Mem:/ {print int(($2-$7)*100/$2)}')",
        "T=''",
        "for z in /sys/class/thermal/thermal_zone*; do case \"$(cat $z/type 2>/dev/null)\" in x86_pkg_temp|*cpu*|*k10temp*|*coretemp*) T=$(cat $z/temp 2>/dev/null); break;; esac; done",
        "if [ -z \"$T\" ]; then for h in /sys/class/hwmon/hwmon*; do case \"$(cat $h/name 2>/dev/null)\" in coretemp|k10temp|zenpower) T=$(cat $h/temp1_input 2>/dev/null); break;; esac; done; fi",
        "if [ -z \"$T\" ]; then T=$(cat /sys/class/thermal/thermal_zone0/temp 2>/dev/null); fi",
        "B=$(cat /sys/class/power_supply/BAT*/capacity 2>/dev/null | head -n1)",
        "BS=$(cat /sys/class/power_supply/BAT*/status 2>/dev/null | head -n1)",
        "P=$(for p in /sys/class/power_supply/*; do [ -r \"$p/online\" ] || continue; [ \"$(cat \"$p/online\" 2>/dev/null)\" = \"1\" ] || continue; [ \"$(cat \"$p/type\" 2>/dev/null)\" = \"Battery\" ] && continue; echo 1; break; done)",
        "BC=0",
        "if [ \"$P\" = \"1\" ] || [ \"$BS\" = \"Charging\" ]; then BC=1; fi",
        "echo \"${C:-0}|${R:-0}|$(( ${T:-0} / 1000 ))|${B:-0}|${BC}\""
    ].join("\n")

    // ================= DATA FETCHER =================
    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!usageFetcher.running) usageFetcher.running = true
        }
    }

    Process {
        id: usageFetcher
        command: ["bash", "-c", root.usageScript]

        stdout: StdioCollector {
            onStreamFinished: {
                let d = this.text.trim().split("|");
                if (d.length < 5 || d[0] === "") return;

                root.valCpu = parseInt(d[0]) || 0;
                root.valRam = parseInt(d[1]) || 0;
                root.valTempC = parseInt(d[2]) || 0;
                root.valBat = parseInt(d[3]) || 0;
                root.valBatCharging = d[4] === "1";

                root.cpuHist = root.pushHist(root.cpuHist, root.valCpu);
                root.ramHist = root.pushHist(root.ramHist, root.valRam);
                root.tempHist = root.pushHist(root.tempHist, root.valTempC);
                root.batHist = root.pushHist(root.batHist, root.valBat);
            }
        }
    }

    // ================= INLINE COMPONENT =================
    // Cincin progres + label/nilai + sparkline
    // ================= UI =================
    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        PanelHeader {
            glyph: 0xF04C5
            title: "USAGE"

            Rectangle {
                Layout.preferredWidth: 14
                Layout.preferredHeight: 2
                color: Theme.cyan
            }
        }

        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: 24
            rowSpacing: 8

            HudGauge {
                label: "CPU"
                glyph: 0xF0EE0
                valueStr: root.valCpu + "%"
                ratio: root.valCpu / 100
                history: root.cpuHist
                histLen: root.histLen
            }
            HudGauge {
                label: "RAM"
                glyph: 0xF035B
                valueStr: root.valRam + "%"
                ratio: root.valRam / 100
                history: root.ramHist
                histLen: root.histLen
            }
            HudGauge {
                label: "TEMP"
                glyph: 0xF050F
                valueStr: root.valTempC > 0 ? root.valTempC + "\u00b0C" : "N/A"
                ratio: root.valTempC / 100
                history: root.tempHist
                histLen: root.histLen
            }
            HudGauge {
                label: "BAT"
                // MDI battery-charging (F0084) saat adaptor tersambung/charging.
                glyph: root.valBatCharging ? 0xF0084 : 0xF0079
                valueStr: root.valBat + "%"
                ratio: root.valBat / 100
                history: root.batHist
                histLen: root.histLen
            }
        }
    }
}
