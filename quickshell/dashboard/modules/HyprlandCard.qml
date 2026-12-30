import QtQuick
import QtQuick.Layouts
import "../components"
import "../services"

SectionCard {
    title: "Hyprland"

    GridLayout {
        Layout.fillWidth: true
        columns: 3
        rowSpacing: 10
        columnSpacing: 10

        PillButton {
            label: "Lock"
            Layout.fillWidth: true
            onClicked: CommandRunner.run("hyprlock")
        }

        PillButton {
            label: "Reload"
            Layout.fillWidth: true
            onClicked: CommandRunner.run("hyprctl reload")
        }

        PillButton {
            label: "Waybar"
            Layout.fillWidth: true
            onClicked: CommandRunner.run("pkill waybar; waybar >/tmp/waybar.log 2>&1 &")
        }
    }
}
