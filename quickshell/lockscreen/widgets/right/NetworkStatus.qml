import QtQuick
import QtQuick.Layouts
import Quickshell.Io

import "../../core"
import "../shared"

CyberBox {
    id: root
    Layout.fillWidth: true
    Layout.preferredHeight: 216

    // ================= STATE =================
    property string netStatus: "Checking..."
    property string valSsid: "--"
    property string valIp: "--"
    property string valIface: "--"
    property string valDownSpeed: "0 B/s"
    property string valUpSpeed: "0 B/s"
    property real valDownBps: 0
    property real valUpBps: 0

    // Riwayat throughput untuk sparkline, sampel setiap 2 detik.
    readonly property int histLen: 22
    property var rxHistory: []
    property var txHistory: []

    property real rxPrev: -1
    property real txPrev: -1
    property string ifacePrev: ""
    property real tsPrev: 0
    readonly property bool isOnline: netStatus === "Connected"

    function pushHistory(history, value) {
        const next = history.concat([Math.max(0, Number(value) || 0)])
        return next.length > histLen ? next.slice(next.length - histLen) : next
    }

    function historyRatio(history, currentValue) {
        let peak = 0
        for (let i = 0; i < history.length; i++)
            peak = Math.max(peak, Number(history[i]) || 0)
        if (peak <= 0) return 0
        return Math.max(0, Math.min(1, currentValue / peak))
    }

    function formatSpeed(bytesPerSec) {
        if (!Number.isFinite(bytesPerSec) || bytesPerSec < 0)
            bytesPerSec = 0
        if (bytesPerSec >= 1073741824)
            return (bytesPerSec / 1073741824).toFixed(1) + " GB/s"
        if (bytesPerSec >= 1048576)
            return (bytesPerSec / 1048576).toFixed(1) + " MB/s"
        if (bytesPerSec >= 1024)
            return (bytesPerSec / 1024).toFixed(1) + " KB/s"
        return Math.floor(bytesPerSec) + " B/s"
    }

    function resetSpeed() {
        root.rxPrev = -1
        root.txPrev = -1
        root.ifacePrev = ""
        root.tsPrev = 0
        root.valDownBps = 0
        root.valUpBps = 0
        root.valDownSpeed = "0 B/s"
        root.valUpSpeed = "0 B/s"
        root.rxHistory = root.pushHistory(root.rxHistory, 0)
        root.txHistory = root.pushHistory(root.txHistory, 0)
    }

    // Output: ONLINE|interface|IPv4|SSID|received bytes|sent bytes
    readonly property string netScript: [
        "IFACE=$(ip route show default 2>/dev/null | awk '{for(i=1;i<=NF;i++) if($i==\"dev\"){print $(i+1); exit}}')",
        "if [ -z \"$IFACE\" ]; then echo OFFLINE; exit 0; fi",
        "IP=$(ip -4 -o addr show dev \"$IFACE\" 2>/dev/null | awk '{print $4}' | cut -d/ -f1 | head -n1)",
        "if [ -d \"/sys/class/net/$IFACE/wireless\" ] || [ -d \"/sys/class/net/$IFACE/phy80211\" ]; then",
        "  SSID=$(iw dev \"$IFACE\" link 2>/dev/null | sed -n 's/^[[:space:]]*SSID: //p')",
        "  if [ -z \"$SSID\" ]; then SSID=$(nmcli -t -f active,ssid dev wifi 2>/dev/null | sed -n 's/^yes://p' | head -n1); fi",
        "  if [ -z \"$SSID\" ]; then SSID='Wi-Fi'; fi",
        "else",
        "  case \"$IFACE\" in en*|eth*) SSID='Wired';; *) SSID=\"$IFACE\";; esac",
        "fi",
        "RX=$(cat /sys/class/net/$IFACE/statistics/rx_bytes 2>/dev/null || echo 0)",
        "TX=$(cat /sys/class/net/$IFACE/statistics/tx_bytes 2>/dev/null || echo 0)",
        "echo \"ONLINE|$IFACE|${IP:---}|$SSID|$RX|$TX\""
    ].join("\n")

    Timer {
        interval: 2000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!netFetcher.running)
                netFetcher.running = true
        }
    }

    Process {
        id: netFetcher
        command: ["sh", "-c", root.netScript]

        stdout: StdioCollector {
            onStreamFinished: {
                const data = this.text.trim().split("|")

                if (data[0] !== "ONLINE" || data.length < 6) {
                    root.netStatus = "Disconnected"
                    root.valSsid = "No connection"
                    root.valIp = "--"
                    root.valIface = "--"
                    root.resetSpeed()
                    return
                }

                const iface = data[1]
                const rxCurrent = Number(data[4])
                const txCurrent = Number(data[5])
                const now = Date.now()

                root.netStatus = "Connected"
                root.valIface = iface
                root.valIp = data[2] || "--"
                root.valSsid = data[3] || iface

                if (root.rxPrev >= 0 && iface === root.ifacePrev && now > root.tsPrev
                        && Number.isFinite(rxCurrent) && Number.isFinite(txCurrent)) {
                    const dt = (now - root.tsPrev) / 1000.0
                    const rxSpeed = Math.max(0, (rxCurrent - root.rxPrev) / dt)
                    const txSpeed = Math.max(0, (txCurrent - root.txPrev) / dt)

                    root.valDownBps = rxSpeed
                    root.valUpBps = txSpeed
                    root.valDownSpeed = root.formatSpeed(rxSpeed)
                    root.valUpSpeed = root.formatSpeed(txSpeed)
                    root.rxHistory = root.pushHistory(root.rxHistory, rxSpeed)
                    root.txHistory = root.pushHistory(root.txHistory, txSpeed)
                } else {
                    // Sampel awal / saat interface berubah: tetapkan baseline tanpa lonjakan palsu.
                    root.valDownBps = 0
                    root.valUpBps = 0
                    root.valDownSpeed = "0 B/s"
                    root.valUpSpeed = "0 B/s"
                    root.rxHistory = root.pushHistory(root.rxHistory, 0)
                    root.txHistory = root.pushHistory(root.txHistory, 0)
                }

                root.ifacePrev = iface
                root.rxPrev = rxCurrent
                root.txPrev = txCurrent
                root.tsPrev = now
            }
        }
    }

    // Minta sparkline menggambar ulang setiap data historis berubah.
    onRxHistoryChanged: rxSpark.requestPaint()
    onTxHistoryChanged: txSpark.requestPaint()

    // ================= UI =================
    ColumnLayout {
        anchors.fill: parent
        spacing: 7

        PanelHeader {
            glyph: 0xF0928
            title: "NETWORK"

            RowLayout {
                spacing: 5

                Rectangle {
                    width: 6
                    height: 6
                    radius: 3
                    color: root.isOnline ? Theme.statusGood
                                         : (root.netStatus === "Checking..." ? Theme.statusWarn : Theme.statusCrit)

                    SequentialAnimation on opacity {
                        running: root.isOnline
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.35; duration: 700 }
                        NumberAnimation { to: 1.0; duration: 700 }
                    }
                }

                Text {
                    text: root.isOnline ? "ONLINE"
                                        : (root.netStatus === "Checking..." ? "SCANNING" : "OFFLINE")
                    font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                    font.pixelSize: 12
                    font.letterSpacing: 1
                    color: root.isOnline ? Theme.statusGood
                                         : (root.netStatus === "Checking..." ? Theme.statusWarn : Theme.statusCrit)
                }
            }
        }

        // Ringkas seperti dua gauge teratas pada panel USAGE.
        GridLayout {
            Layout.fillWidth: true
            columns: 2
            columnSpacing: 18
            rowSpacing: 2

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: "SSID / LINK"
                    font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                    font.pixelSize: Theme.animeNight ? 11 : 9
                    font.letterSpacing: 1
                    color: Theme.textMuted
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: String.fromCodePoint(0xF1EB)
                        font.family: Theme.fontPrimary
                        font.pixelSize: 12
                        color: root.isOnline ? Theme.cyan : Theme.textMuted
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.valSsid
                        elide: Text.ElideRight
                        font.family: Theme.fontPrimary
                        font.pixelSize: Theme.fontBase
                        color: root.isOnline ? Theme.textMain : Theme.textMuted
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: "IPv4 ADDRESS"
                    font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                    font.pixelSize: Theme.animeNight ? 11 : 9
                    font.letterSpacing: 1
                    color: Theme.textMuted
                }

                Text {
                    Layout.fillWidth: true
                    text: root.valIp
                    elide: Text.ElideRight
                    font.family: Theme.fontPrimary
                    font.pixelSize: Theme.fontBase
                    color: root.isOnline ? Theme.textMain : Theme.textMuted
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 1
            color: Theme.borderDark
        }

        // Dua telemetry meter: ring aktivitas + angka + sparkline, tanpa progress bar.
        GridLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            columns: 2
            columnSpacing: 16
            rowSpacing: 2

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 7

                Item {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34

                    Canvas {
                        id: rxRing
                        anchors.fill: parent
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            const cx = width / 2
                            const cy = height / 2
                            const radius = Math.min(width, height) * 0.39
                            ctx.beginPath()
                            ctx.arc(cx, cy, radius, 0, Math.PI * 2)
                            ctx.lineWidth = 2.5
                            ctx.strokeStyle = Theme.borderDark.toString()
                            ctx.stroke()
                            const ratio = root.historyRatio(root.rxHistory, root.valDownBps)
                            if (ratio > 0) {
                                ctx.beginPath()
                                ctx.arc(cx, cy, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * ratio)
                                ctx.lineWidth = 2.5
                                ctx.lineCap = "round"
                                ctx.strokeStyle = Theme.cyan.toString()
                                ctx.stroke()
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "↓"
                        font.family: Theme.fontPrimary
                        font.pixelSize: 17
                        color: Theme.cyan
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: "RECEIVE"
                        font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                        font.pixelSize: Theme.animeNight ? 11 : 9
                        font.letterSpacing: 1
                        color: Theme.textMuted
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.valDownSpeed
                        elide: Text.ElideRight
                        font.family: Theme.fontPrimary
                        font.pixelSize: 12
                        font.bold: true
                        color: Theme.textMain
                    }

                    Text {
                        text: "INBOUND / RX"
                        font.family: Theme.fontPrimary
                        font.pixelSize: Theme.animeNight ? 11 : 8
                        color: Theme.cyan
                    }
                }

                Canvas {
                    id: rxSpark
                    Layout.preferredWidth: 42
                    Layout.preferredHeight: 24
                    visible: true
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.beginPath()
                        ctx.moveTo(0, height - 2)
                        ctx.lineTo(width, height - 2)
                        ctx.lineWidth = 1
                        ctx.strokeStyle = Theme.borderDark.toString()
                        ctx.stroke()

                        const values = root.rxHistory
                        if (values.length < 2) return
                        let peak = 1
                        for (let i = 0; i < values.length; i++) peak = Math.max(peak, Number(values[i]) || 0)
                        ctx.beginPath()
                        for (let i = 0; i < values.length; i++) {
                            const x = (i / (values.length - 1)) * width
                            const y = height - 3 - ((Number(values[i]) || 0) / peak) * (height - 7)
                            if (i === 0) ctx.moveTo(x, y)
                            else ctx.lineTo(x, y)
                        }
                        ctx.lineWidth = 1.5
                        ctx.lineJoin = "round"
                        ctx.lineCap = "round"
                        ctx.strokeStyle = Theme.cyan.toString()
                        ctx.stroke()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 7

                Item {
                    Layout.preferredWidth: 34
                    Layout.preferredHeight: 34

                    Canvas {
                        id: txRing
                        anchors.fill: parent
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.clearRect(0, 0, width, height)
                            const cx = width / 2
                            const cy = height / 2
                            const radius = Math.min(width, height) * 0.39
                            ctx.beginPath()
                            ctx.arc(cx, cy, radius, 0, Math.PI * 2)
                            ctx.lineWidth = 2.5
                            ctx.strokeStyle = Theme.borderDark.toString()
                            ctx.stroke()
                            const ratio = root.historyRatio(root.txHistory, root.valUpBps)
                            if (ratio > 0) {
                                ctx.beginPath()
                                ctx.arc(cx, cy, radius, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * ratio)
                                ctx.lineWidth = 2.5
                                ctx.lineCap = "round"
                                ctx.strokeStyle = Theme.statusGood.toString()
                                ctx.stroke()
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "↑"
                        font.family: Theme.fontPrimary
                        font.pixelSize: 17
                        color: Theme.statusGood
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        text: "TRANSMIT"
                        font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                        font.pixelSize: Theme.animeNight ? 11 : 9
                        font.letterSpacing: 1
                        color: Theme.textMuted
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.valUpSpeed
                        elide: Text.ElideRight
                        font.family: Theme.fontPrimary
                        font.pixelSize: 12
                        font.bold: true
                        color: Theme.textMain
                    }

                    Text {
                        text: "OUTBOUND / TX"
                        font.family: Theme.fontPrimary
                        font.pixelSize: Theme.animeNight ? 11 : 8
                        color: Theme.statusGood
                    }
                }

                Canvas {
                    id: txSpark
                    Layout.preferredWidth: 42
                    Layout.preferredHeight: 24
                    visible: true
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.clearRect(0, 0, width, height)
                        ctx.beginPath()
                        ctx.moveTo(0, height - 2)
                        ctx.lineTo(width, height - 2)
                        ctx.lineWidth = 1
                        ctx.strokeStyle = Theme.borderDark.toString()
                        ctx.stroke()

                        const values = root.txHistory
                        if (values.length < 2) return
                        let peak = 1
                        for (let i = 0; i < values.length; i++) peak = Math.max(peak, Number(values[i]) || 0)
                        ctx.beginPath()
                        for (let i = 0; i < values.length; i++) {
                            const x = (i / (values.length - 1)) * width
                            const y = height - 3 - ((Number(values[i]) || 0) / peak) * (height - 7)
                            if (i === 0) ctx.moveTo(x, y)
                            else ctx.lineTo(x, y)
                        }
                        ctx.lineWidth = 1.5
                        ctx.lineJoin = "round"
                        ctx.lineCap = "round"
                        ctx.strokeStyle = Theme.statusGood.toString()
                        ctx.stroke()
                    }
                }
            }
        }
    }

    onValDownBpsChanged: rxRing.requestPaint()
    onValUpBpsChanged: txRing.requestPaint()
}
