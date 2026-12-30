pragma Singleton
import QtQuick
import Quickshell.Io

QtObject {
    id: state
    property bool active: false
    property bool failed: false
    readonly property bool busy: inhibitor.running && !active

    function toggle() {
        if (busy) return
        if (active) {
            inhibitor.write("stop\n")
        } else {
            failed = false
            inhibitor.running = true
        }
    }

    // The child only prints READY after logind grants the lock.
    // Closing the bar also closes stdin, releasing this inhibitor alone.
    property Process inhibitor: Process {
        stdinEnabled: true
        command: ["systemd-inhibit", "--what=idle", "--mode=block",
                  "--who=quickshell-bar", "--why=Manual keep awake",
                  "sh", "-c", "echo READY; read -r stop"]
        stdout: SplitParser {
            onRead: data => { if (data.trim() === "READY") state.active = true }
        }
        onExited: code => {
            state.active = false
            state.failed = code !== 0
        }
    }
}
