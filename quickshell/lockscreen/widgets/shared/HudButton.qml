import QtQuick
import QtQuick.Layouts

import "../../core"

Text {
    id: btn
    property color tint: Theme.textMain
    signal clicked()

    font.family: Theme.fontPrimary
    font.pixelSize: 18
    color: tint
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter

    MouseArea {
        anchors.fill: parent
        anchors.margins: -4
        cursorShape: Qt.PointingHandCursor
        onClicked: btn.clicked()
    }
}
