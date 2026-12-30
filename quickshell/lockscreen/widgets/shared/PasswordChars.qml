import QtQuick
import "../../core"

Row {
    id: root
    spacing: 8

    // Properti yang ditembak dari PasswordField.qml
    property int length: 0
    property int cursorPosition: 0
    property color shapeColor: Theme.cyan

    Repeater {
        model: root.length

        // Bentuk karakter password (Dash / Garis Sci-Fi)
        Rectangle {
            width: 16
            height: 4
            radius: 1
            color: root.shapeColor
            anchors.verticalCenter: parent.verticalCenter

            // Efek glow tipis
            border.color: root.shapeColor
            border.width: 1
            opacity: 0.9

            // Animasi nembak pas lu ngetik karakter baru
            NumberAnimation on width {
                from: 0
                to: 16
                duration: 150
                easing.type: Easing.OutBack
            }

            NumberAnimation on opacity {
                from: 0
                to: 0.9
                duration: 150
            }
        }
    }
}
