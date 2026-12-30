import QtQuick
import "../../core"
import ".." as Modules

Rectangle {
    id: button
    implicitWidth: 34
    implicitHeight: 30
    radius: Theme.buttonRadius
    readonly property color accent: Idle.failed ? Theme.danger : Theme.animeNight ? (Idle.active ? Theme.accent : Theme.textSecondary) : Idle.active ? Theme.statusGood : Theme.cyan
    border.color: Theme.withAlpha(accent, Idle.active ? 0.95 : 0.35)
    color: Theme.withAlpha(accent, Idle.active ? 0.15 : 0.04)
    Behavior on color { ColorAnimation { duration: 140 } }
    Modules.NightHover {}
    Text {
        anchors.centerIn: parent
        text: Idle.failed ? "!" : Idle.busy ? "…" : "\uf0f4"
        font.family: Theme.iconFontFamily
        font.pixelSize: 15
        color: button.accent
    }
    MouseArea {
        cursorShape: Qt.PointingHandCursor
        anchors.fill: parent
        onClicked: Idle.toggle()
    }
}
