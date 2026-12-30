import QtQuick
import QtQuick.Layouts

import "../../core"

RowLayout {
    id: m
    property string label: ""
    property string speedVal: ""
    property real fillRatio: 0

    Layout.fillWidth: true
    spacing: 12

    Text {
        Layout.preferredWidth: 110
        Layout.alignment: Qt.AlignBottom
        text: m.label
        font.family: Theme.fontPrimary
        font.pixelSize: Theme.fontSmall
        color: Theme.cyan
    }

    ColumnLayout {
        Layout.fillWidth: true
        spacing: 3

        Text {
            Layout.fillWidth: true
            horizontalAlignment: Text.AlignRight
            text: m.speedVal
            font.family: Theme.fontPrimary
            font.pixelSize: Theme.fontSmall
            color: Theme.textMain
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 4
            color: Theme.borderDark

            Rectangle {
                height: parent.height
                width: Math.max(parent.width * m.fillRatio, 2)
                color: Theme.cyan
                Behavior on width { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
            }
        }
    }
}
