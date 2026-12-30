import QtQuick
import QtQuick.Layouts
import "."

Rectangle {
    id: root

    property string label: "Button"
    property color bgColor: Theme.card2
    property color fgColor: Theme.fg
    property bool big: false

    signal clicked()

    Layout.fillWidth: false
    implicitWidth: big ? 68 : Math.max(71, textItem.implicitWidth + 28)
    implicitHeight: big ? 42 : 36
    radius: implicitHeight / 2

    color: mouse.containsMouse ? Qt.lighter(bgColor, 1.18) : bgColor
    border.color: "#32284e"
    border.width: 1

    Text {
        id: textItem
        anchors.centerIn: parent
        text: root.label
        color: root.fgColor
        font.pixelSize: root.big ? 18 : 13
        font.bold: true
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }
}
