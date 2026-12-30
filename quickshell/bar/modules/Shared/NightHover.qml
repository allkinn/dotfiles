import QtQuick
import "../../core"

Item {
    id: highlight
    property bool accentLine: false
    anchors.fill: parent
    anchors.margins: -2
    visible: Theme.animeNight
    HoverHandler { id: pointer; margin: 2; blocking: false }
    Rectangle {
        anchors.fill: parent
        radius: Math.min(Theme.buttonRadius, height / 2)
        color: Theme.withAlpha(Theme.accent, 0.13)
        border.color: Theme.withAlpha(Theme.cyan, 0.65)
        opacity: pointer.hovered ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 170; easing.type: Easing.OutCubic } }
    }
    Rectangle {
        visible: highlight.accentLine
        anchors.horizontalCenter: parent.horizontalCenter
        y: (highlight.height - Theme.barHeight) / 2 + 4
        width: Math.min(44, highlight.width - 6)
        height: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" }
            GradientStop { position: 0.5; color: Theme.accent }
            GradientStop { position: 1; color: "transparent" }
        }
        Rectangle {
            anchors.centerIn: parent
            width: parent.width
            height: 5
            radius: 2.5
            color: Theme.withAlpha(Theme.accent, 0.12)
        }
    }
}
