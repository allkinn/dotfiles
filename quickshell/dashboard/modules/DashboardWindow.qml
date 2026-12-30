import QtQuick
import QtQuick.Layouts
import Quickshell
import "../components"

PanelWindow {
    id: dash

    screen: Quickshell.screens.find(s => s.name === "eDP-1") || Quickshell.screens[0]

    anchors {
        top: true
        left: true
        bottom: true
    }

    margins {
        top: 50
        left: 20
        bottom: 20
    }

    implicitWidth: 430
    color: "transparent"
    aboveWindows: true
    focusable: true
    exclusionMode: ExclusionMode.Ignore

    Rectangle {
        anchors.fill: parent
        radius: 26
        color: Theme.bg
        border.color: Theme.border
        border.width: 1

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 14

            Header {}

            AudioCard {}
            BrightnessCard {}
            MediaCard {}
            HyprlandCard {}
            NetworkCard {}

            Item {
                Layout.fillHeight: true
            }

            PowerCard {}
        }
    }
}
