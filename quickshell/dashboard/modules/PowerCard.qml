import QtQuick
import QtQuick.Layouts
import "../components"
import "../services"

RowLayout {
    Layout.fillWidth: true
    spacing: 10

    PillButton {
        label: "Logout"
        bgColor: Theme.card2
        onClicked: CommandRunner.run("hyprctl dispatch 'hl.dsp.exit()'")
    }

    PillButton {
        label: "Reboot"
        bgColor: Theme.card2
        onClicked: CommandRunner.run("systemctl reboot")
    }

    PillButton {
        label: "Shutdown"
        bgColor: Theme.danger
        fgColor: Theme.darkText
        onClicked: CommandRunner.run("systemctl poweroff")
    }
}
