import QtQuick
import QtQuick.Layouts
import "."

Rectangle {
    id: root

    property string title: "Section"
    default property alias content: body.data

    Layout.fillWidth: true
    implicitHeight: body.implicitHeight + 58

    radius: 20
    color: Theme.card
    border.color: Theme.borderSoft
    border.width: 1

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 12

        Text {
            text: root.title
            color: Theme.fg
            font.pixelSize: 15
            font.bold: true
        }

        ColumnLayout {
            id: body
            Layout.fillWidth: true
            spacing: 12
        }
    }
}
