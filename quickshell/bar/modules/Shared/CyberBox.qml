import QtQuick
import QtQuick.Shapes

import "../../core"

Item {
    id: root

    // Properti yang bisa di-override dari luar
    property int cutSize: 12          // potongan kiri-atas & kanan-bawah
    property int minorCut: 0                      // potongan kanan-atas & kiri-bawah (0 = siku)
    property int borderWidth: 1
    property int accentLen: 24                    // panjang aksen terang di sudut yang dipotong
    property int contentMargin: cutSize + 4
    property color borderColor: Theme.glass ? Theme.glassBorder : Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.7)
    property color accentColor: Theme.cyan
    property color bgColor: Theme.withAlpha(Theme.bgPanel, Theme.animeNight ? Theme.panelOpacity : Theme.glass ? 0.72 : 0.96)

    // Default property alias agar komponen ini bisa diisi children langsung
    default property alias content: container.data

    Rectangle {
        visible: Theme.glass
        anchors.fill: parent
        radius: Math.min(root.height / 2, Theme.animeNight ? Theme.cardRadius : root.cutSize + 5)
        border.width: root.borderWidth
        border.color: root.borderColor
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.tint(root.bgColor, Theme.animeNight ? "#0E8BAAFF" : "#20ffffff") }
            GradientStop { position: 0.1; color: Theme.animeNight ? root.bgColor : Qt.tint(root.bgColor, "#1Dffffff") }
            GradientStop { position: 1; color: Theme.animeNight ? Qt.tint(root.bgColor, "#660B1020") : root.bgColor }
        }
        Rectangle {
            visible: Theme.animeNight
            anchors.top: parent.top
            anchors.topMargin: 1
            anchors.horizontalCenter: parent.horizontalCenter
            width: parent.width - 2 * Theme.cardRadius
            height: 1
            color: Theme.withAlpha(Theme.cyan, 0.16)
        }
    }

    Shape {
        id: hudShape
        visible: !Theme.glass
        anchors.fill: parent
        layer.enabled: true
        layer.samples: 4

        // Badan panel
        ShapePath {
            strokeWidth: root.borderWidth
            strokeColor: root.borderColor
            fillColor: root.bgColor
            joinStyle: ShapePath.MiterJoin

            startX: root.cutSize; startY: 0
            PathLine { x: root.width - root.minorCut; y: 0 }                       // atas
            PathLine { x: root.width; y: root.minorCut }                           // kanan-atas
            PathLine { x: root.width; y: root.height - root.cutSize }              // kanan
            PathLine { x: root.width - root.cutSize; y: root.height }              // kanan-bawah (potong)
            PathLine { x: root.minorCut; y: root.height }                          // bawah
            PathLine { x: 0; y: root.height - root.minorCut }                      // kiri-bawah
            PathLine { x: 0; y: root.cutSize }                                     // kiri
            PathLine { x: root.cutSize; y: 0 }                                     // kiri-atas (potong)
        }

        // Aksen terang di sudut kiri-atas
        ShapePath {
            strokeWidth: 2
            strokeColor: root.accentColor
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            joinStyle: ShapePath.MiterJoin

            startX: 1; startY: root.cutSize + root.accentLen
            PathLine { x: 1; y: root.cutSize }
            PathLine { x: root.cutSize; y: 1 }
            PathLine { x: root.cutSize + root.accentLen; y: 1 }
        }

        // Aksen terang di sudut kanan-bawah
        ShapePath {
            strokeWidth: 2
            strokeColor: root.accentColor
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            joinStyle: ShapePath.MiterJoin

            startX: root.width - 1; startY: root.height - root.cutSize - root.accentLen
            PathLine { x: root.width - 1; y: root.height - root.cutSize }
            PathLine { x: root.width - root.cutSize; y: root.height - 1 }
            PathLine { x: root.width - root.cutSize - root.accentLen; y: root.height - 1 }
        }
    }

    // Container internal untuk menampung konten
    Item {
        id: container
        anchors.fill: parent
        anchors.margins: root.contentMargin
    }
}
