import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell

import "../../core"

Item {
    id: root

    // Properties retained for compatibility with existing shell.qml usage.
    property string userName: Quickshell.env("USER") || "operator"
    property string accountLabel: "LOCAL ACCOUNT"
    property string avatarPath: ""
    property real uiScale: 1.0
    readonly property bool softwareRendering: GraphicsInfo.api === GraphicsInfo.Software

    implicitWidth: 88 * uiScale
    implicitHeight: 88 * uiScale
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    Item {
        id: avatarStage
        anchors.centerIn: parent
        width: 86 * root.uiScale
        height: 86 * root.uiScale

        // Quiet neon outer ring.
        Rectangle {
            id: outerRing
            anchors.centerIn: parent
            width: (Theme.glass ? 244 : 264) * root.uiScale
            height: width
            radius: width / 2
            color: Theme.animeNight ? Theme.bgPanel : Theme.glass ? Qt.rgba(1, 1, 1, 0.12) : "transparent"
            border.width: 1 * root.uiScale
            border.color: Theme.glass ? Theme.glassBorder : Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.42)
        }

        // Small technical marks orbit around the profile, keeping the HUD identity
        // without adding labels or extra UI text.
        Item {
            id: orbitMarks
            visible: !Theme.glass || Theme.animeNight
            anchors.centerIn: outerRing
            width: outerRing.width
            height: outerRing.height

            NumberAnimation on rotation {
                running: orbitMarks.visible
                from: 0
                to: 360
                duration: 26000
                loops: Animation.Infinite
            }

            Repeater {
                model: 16
                delegate: Rectangle {
                    id: orbitTick
                    required property int index
                    width: (index % 4 === 0 ? 3 : 2) * root.uiScale
                    height: (index % 4 === 0 ? 7 : 3) * root.uiScale
                    x: orbitMarks.width / 2 - width / 2
                    y: 0
                    radius: root.uiScale
                    color: Theme.animeNight && index % 8 === 4 ? Theme.accent
                         : index % 4 === 0 ? Theme.cyan : Theme.textMuted
                    opacity: index % 4 === 0 ? 0.95 : 0.52

                    transform: Rotation {
                        origin.x: orbitTick.width / 2
                        origin.y: orbitMarks.height / 2
                        angle: index * 22.5
                    }
                }
            }
        }

        // Dark circular backing gives the image a clean, defined edge.
        Rectangle {
            id: photoWell
            anchors.centerIn: parent
            width: 220 * root.uiScale
            height: 220 * root.uiScale
            radius: width / 2
            color: Theme.glass ? Theme.bgPanel : Qt.rgba(3 / 255, 11 / 255, 22 / 255, 1)
            border.width: 1 * root.uiScale
            border.color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.72)
        }

        Image {
            id: avatarPhoto
            anchors.centerIn: photoWell
            width: 220 * root.uiScale
            height: 220 * root.uiScale
            source: root.avatarPath.length > 0
                    ? root.avatarPath
                    : ("file://" + (Quickshell.env("HOME") || "") + "/.face")
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            visible: false
        }

        Rectangle {
            id: avatarMask
            width: avatarPhoto.width
            height: avatarPhoto.height
            radius: width / 2
            color: "white"
            visible: false
            layer.enabled: true
        }

        MultiEffect {
            id: maskedAvatar
            anchors.centerIn: photoWell
            width: avatarPhoto.width
            height: avatarPhoto.height
            source: avatarPhoto
            maskEnabled: true
            maskSource: avatarMask
            maskThresholdMin: 0.5
            maskSpreadAtMin: 0.08
            autoPaddingEnabled: false
            visible: !root.softwareRendering && avatarPhoto.status === Image.Ready
        }

        // Renderer software Qt tidak menjalankan shader mask MultiEffect.
        Canvas {
            id: softwareAvatar
            anchors.fill: photoWell
            visible: root.softwareRendering && avatarPhoto.status === Image.Ready
            onVisibleChanged: if (visible) loadImage(avatarPhoto.source)
            onImageLoaded: requestPaint()
            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                if (!isImageLoaded(avatarPhoto.source)) return
                ctx.save()
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, width / 2, 0, 2 * Math.PI)
                ctx.clip()
                ctx.drawImage(avatarPhoto.source, 0, 0, width, height)
                ctx.restore()
            }
        }

        Rectangle {
            visible: Theme.glass
            anchors.fill: photoWell
            radius: width / 2
            color: "transparent"
            border.width: 2 * root.uiScale
            border.color: Qt.rgba(1, 1, 1, 0.55)
        }

        // No text fallback: show a simple profile silhouette when no photo exists.
        Item {
            id: fallbackPerson
            anchors.centerIn: photoWell
            width: 38 * root.uiScale
            height: 40 * root.uiScale
            visible: avatarPhoto.status !== Image.Ready

            Rectangle {
                width: 15 * root.uiScale
                height: 15 * root.uiScale
                radius: width / 2
                anchors.horizontalCenter: parent.horizontalCenter
                y: 2 * root.uiScale
                color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.82)
            }

            Rectangle {
                width: 30 * root.uiScale
                height: 18 * root.uiScale
                radius: width / 2
                anchors.horizontalCenter: parent.horizontalCenter
                y: 22 * root.uiScale
                color: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.62)
            }
        }
    }
}
