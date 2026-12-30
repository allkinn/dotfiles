pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

QtObject {
    id: root
    property var data: null
    property var history: []
    property string message: ""
    readonly property int pct: data ? data.pct : Math.round((UPower.displayDevice ? UPower.displayDevice.percentage : 0) * 100)
    readonly property bool charging: data ? data.status === "Charging" : !UPower.onBattery
    readonly property bool draining: data ? data.status === "Discharging" : UPower.onBattery
    readonly property color accent: charging ? Theme.success : pct <= 10 ? Theme.danger :
        pct <= 20 ? Theme.warning : pct <= 50 ? Theme.textMain : Theme.cyan
    readonly property bool changing: threshold.running

    function toggleAuto() { sampler.write("toggle\n") }
    function toggleLimit() {
        if (!data || !data.supported || changing) return
        message = ""
        threshold.command = ["busctl", "--system", "call", "org.freedesktop.UPower",
            "/org/freedesktop/UPower/devices/battery_BAT0", "org.freedesktop.UPower.Device",
            "EnableChargeThreshold", "b", data.limited ? "false" : "true"]
        threshold.running = true
    }
    function accept(next) {
        if (next.error) {
            data = null
            return
        }
        if (!data || next.status !== data.status) history = []
        data = next
        history = history.slice(-59).concat([next.watts])
        if (next.alert) {
            Quickshell.execDetached(["notify-send", "-a", "Power HUD", "-u",
                next.alert <= 10 ? "critical" : "normal", "-i", "battery-low",
                "Baterai " + next.pct + "%", "Sambungkan charger untuk mengisi daya."])
        }
    }
    property Process sampler: Process {
        running: true
        stdinEnabled: true
        command: ["python3", "-B", "-u", Quickshell.shellPath("battery.py")]
        stdout: SplitParser {
            onRead: line => root.accept(JSON.parse(line))
        }
        onExited: {
            root.data = null
            retry.start()
        }
    }
    property Timer retry: Timer {
        interval: 10000
        onTriggered: root.sampler.running = true
    }
    property Process threshold: Process {
        onExited: code => {
            root.message = code === 0 ? "" : "Batas gagal diubah. Cek izin UPower."
            root.sampler.write("refresh\n")
        }
    }
}
