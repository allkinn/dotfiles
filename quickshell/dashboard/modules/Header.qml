import QtQuick
import QtQuick.Layouts
import "../components"

RowLayout {
    Layout.fillWidth: true

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 2

        Text {
            text: "Control Center"
            color: Theme.fg
            font.pixelSize: 22
            font.bold: true
        }

        Text {
            text: "Arch • Hyprland • eDP-1"
            color: Theme.sub
            font.pixelSize: 13
        }
    }
}
