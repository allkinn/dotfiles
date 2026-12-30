import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

import "../../core"
import "../shared"

CyberBox {
    id: root
    Layout.fillWidth: true
    Layout.preferredHeight: 275

    // ================= STATE =================
    property string valOs: "Arch Linux"
    property string valKernel: "..."
    property string valWm: "Hyprland"
    property string valShell: "..."
    property string valUptime: "..."
    property string valPackages: "..."
    property string valHost: "..."

    // Format output: OS|kernel|wm|shell|uptime|packages|host
    readonly property string infoScript: [
        "OS=$(. /etc/os-release 2>/dev/null; echo \"${PRETTY_NAME:-Arch Linux}\")",
        "KERNEL=$(uname -r)",
        "WMV=$(hyprctl version 2>/dev/null | head -n1 | awk '{print $2}')",
        "case \"$WMV\" in [0-9]*) WM=\"Hyprland $WMV\";; *) WM=\"${XDG_CURRENT_DESKTOP:-Hyprland}\";; esac",
        "SHP=\"${SHELL:-/bin/bash}\"",
        "SHN=$(basename \"$SHP\")",
        "case \"$SHN\" in",
        "  bash) SHV=$(\"$SHP\" -c 'echo ${BASH_VERSION%%(*}' 2>/dev/null);;",
        "  zsh) SHV=$(\"$SHP\" --version 2>/dev/null | awk '{print $2}');;",
        "  fish) SHV=$(\"$SHP\" --version 2>/dev/null | awk '{print $3}');;",
        "  *) SHV='';;",
        "esac",
        "UP=$(awk '{s=int($1); d=int(s/86400); h=int((s%86400)/3600); m=int((s%3600)/60); if (d>0) printf \"%d day%s, %dh %dm\", d, (d>1?\"s\":\"\"), h, m; else if (h>0) printf \"%dh %dm\", h, m; else printf \"%dm\", m}' /proc/uptime)",
        "PK=$(pacman -Qq 2>/dev/null | wc -l)",
        "case \"$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)\" in",
        "  LENOVO|Lenovo) HOST=$(cat /sys/class/dmi/id/product_version 2>/dev/null);;",
        "  *) HOST=$(cat /sys/class/dmi/id/product_name 2>/dev/null);;",
        "esac",
        "if [ -z \"$HOST\" ] || [ \"$HOST\" = \"None\" ]; then HOST=$(cat /proc/sys/kernel/hostname 2>/dev/null); fi",
        "echo \"$OS|$KERNEL|$WM|$SHN $SHV|$UP|$PK (pacman)|$HOST\""
    ].join("\n")

    // ================= DATA FETCHER =================
    Timer {
        interval: 60000 // uptime ikut segar kalau layar lama terkunci
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!infoFetcher.running) infoFetcher.running = true
        }
    }

    Process {
        id: infoFetcher
        command: ["sh", "-c", root.infoScript]

        stdout: StdioCollector {
            onStreamFinished: {
                let d = this.text.trim().split("|");
                if (d.length < 7) return;
                root.valOs = d[0];
                root.valKernel = d[1];
                root.valWm = d[2];
                root.valShell = d[3].trim();
                root.valUptime = d[4];
                root.valPackages = d[5];
                root.valHost = d[6];
            }
        }
    }

    // ================= INLINE COMPONENT =================
    // ================= UI =================
    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        PanelHeader {
            glyph: 0xF048B
            title: "SYSTEM INFO"

            Rectangle {
                Layout.preferredWidth: 14
                Layout.preferredHeight: 2
                color: Theme.cyan
            }
        }

        HudInfoRow { label: "OS";       value: root.valOs }
        HudInfoRow { label: "KERNEL";   value: root.valKernel }
        HudInfoRow { label: "WM";       value: root.valWm }
        HudInfoRow { label: "SHELL";    value: root.valShell }
        HudInfoRow { label: "UPTIME";   value: root.valUptime }
        HudInfoRow { label: "PACKAGES"; value: root.valPackages }
        HudInfoRow { label: "HOST";     value: root.valHost }

        Item { Layout.fillHeight: true }
    }
}
