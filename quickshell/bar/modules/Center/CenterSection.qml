import QtQuick
import QtQuick.Shapes
import ".." as Modules
import "../../core"

Column {
    spacing: 2
    Modules.ActiveWindowPath {
        anchors.horizontalCenter: parent.horizontalCenter
    }
    Item {
        id: frame
        anchors.horizontalCenter: parent.horizontalCenter
        width: workspaces.implicitWidth + 32
        height: 26
        Rectangle {
            anchors.fill: parent
            visible: Theme.glass
            radius: height / 2
            color: Theme.withAlpha(Theme.bgBase, 0.42)
            border.color: Theme.glassBorder
        }
        Shape {
            visible: !Theme.glass
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 4
            ShapePath {
                fillColor: Theme.cyanDim
                strokeColor: Theme.withAlpha(Theme.cyan, 0.46)
                strokeWidth: 1
                startX: 9; startY: 1
                PathLine { x: frame.width - 1; y: 1 }
                PathLine { x: frame.width - 1; y: 17 }
                PathLine { x: frame.width - 9; y: 25 }
                PathLine { x: 1; y: 25 }
                PathLine { x: 1; y: 9 }
                PathLine { x: 9; y: 1 }
            }
        }
        Repeater {
            model: Theme.glass ? 0 : 2
            delegate: Rectangle {
                required property int index
                width: 18
                height: 2
                x: index ? frame.width - 27 : 9
                y: index ? 24 : 0
                color: Theme.cyanGlow
            }
        }
        Modules.Workspaces {
            id: workspaces
            anchors.centerIn: parent
        }
    }
}
