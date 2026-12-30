import Quickshell
import Quickshell.Wayland
import QtQuick
import "./modules" as Modules
import "./core"

ShellRoot {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: panel
            property var modelData
            screen: modelData
            // Klik ganda pada daftar Wi-Fi atau Bluetooth mengubah status koneksi.

            anchors {
                top: true
                left: true
                right: true
            }

            implicitHeight: Theme.barHeight + (Theme.barMargin * 2)
            color: "transparent"
            exclusiveZone: implicitHeight

            WlrLayershell.layer: WlrLayershell.Top
            WlrLayershell.namespace: "quickshell-bar"

            // Setiap layar memakai tema aktif, status Settings, dan timer tracker.
            Modules.Bar {
                anchors.fill: parent
                panelWindow: panel
            }
        }
    }
}
