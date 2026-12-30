import ".." as Modules
import "../../core"
// Bar utama: kiri, tengah, kanan, serta popup dashboard terpisah.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell

Item {
    id: bar

    property var panelWindow: null
    property bool dashboardOpen: false

    Rectangle {
        anchors.fill: frame
        visible: Theme.glass
        radius: Theme.animeNight ? Theme.cardRadius : height / 2
        antialiasing: true
        border.color: Theme.animeNight ? "transparent" : Theme.withAlpha(Theme.textMain, 0.42)
        gradient: Gradient {
            GradientStop { position: 0; color: Theme.animeNight ? Theme.withAlpha(Theme.bgPanelHover, 0.96) : Theme.withAlpha(Theme.accent, 0.23) }
            GradientStop { position: 0.12; color: Theme.animeNight ? Theme.withAlpha(Theme.bgPanel, 0.94) : Theme.withAlpha(Theme.bgPanelHover, 0.48) }
            GradientStop { position: 1; color: Theme.withAlpha(Theme.bgBase, Theme.animeNight ? 0.92 : 0.43) }
        }
    }

    Canvas {
        anchors.fill: frame
        visible: Theme.animeNight
        onVisibleChanged: if (visible) requestPaint()
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            const edge = ctx.createLinearGradient(0, 0, width, height)
            edge.addColorStop(0, Theme.cyan)
            edge.addColorStop(0.12, Theme.withAlpha(Theme.cyan, 0.4))
            edge.addColorStop(0.5, Theme.withAlpha(Theme.accent, 0.32))
            edge.addColorStop(0.88, Theme.withAlpha(Theme.accent, 0.4))
            edge.addColorStop(1, Theme.accent)
            ctx.strokeStyle = edge
            ctx.lineWidth = 1
            ctx.beginPath()
            ctx.roundedRect(0.5, 0.5, width - 1, height - 1, Theme.cardRadius, Theme.cardRadius)
            ctx.stroke()
        }
    }

    Shape {
        id: frame
        visible: !Theme.glass

        anchors.fill: parent
        anchors.margins: Theme.barMargin
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        layer.enabled: true
        layer.samples: 4

        ShapePath {
            strokeColor: Theme.withAlpha(Theme.cyan, 0.44)
            strokeWidth: 1
            fillColor: Theme.withAlpha(Theme.bgPanel, 0.94)
            startX: 12
            startY: 1

            PathLine {
                x: frame.width - 1
                y: 1
            }

            PathLine {
                x: frame.width - 1
                y: frame.height - 12
            }

            PathLine {
                x: frame.width - 12
                y: frame.height - 1
            }

            PathLine {
                x: 1
                y: frame.height - 1
            }

            PathLine {
                x: 1
                y: 12
            }

            PathLine {
                x: 12
                y: 1
            }

        }

        Repeater {
            model: 2

            delegate: Rectangle {
                width: 66
                height: 2
                x: index ? frame.width - 78 : 12
                y: index ? frame.height - 2 : 0
                color: Theme.cyanGlow
            }

        }

    }

    Modules.LeftSection {
        anchors.left: frame.left
        anchors.leftMargin: 16
        anchors.verticalCenter: frame.verticalCenter
        room: center.x - x - 10
    }

    Modules.CenterSection {
        id: center

        anchors.verticalCenter: frame.verticalCenter
        x: Math.max(66, Math.min((bar.width - width) / 2, rightSide.x - width - 10))

    }

    Modules.RightSection {
        id: rightSide

        anchors.right: frame.right
        anchors.rightMargin: 16
        anchors.verticalCenter: frame.verticalCenter
        panelWindow: bar.panelWindow
        dashboardOpen: bar.dashboardOpen
        onDashboardRequested: bar.dashboardOpen = !bar.dashboardOpen
    }

    // Dashboard lives in a real popup surface, so it is not clipped by the bar height.
    PopupWindow {
        id: dashboardPopup

        anchor.window: bar.panelWindow
        // CyberBox punya inset 1 px di dalam popup.
        anchor.rect.x: Math.max(0, frame.x + frame.width - dashboardPopup.implicitWidth + 1)
        anchor.rect.y: bar.panelWindow ? bar.panelWindow.height : 0
        implicitWidth: 332
        implicitHeight: Theme.glass ? 326 : 338
        visible: bar.dashboardOpen
        color: "transparent"
        grabFocus: true
        onVisibleChanged: {
            if (!visible && bar.dashboardOpen)
                bar.dashboardOpen = false;

        }

        Loader {
            anchors.fill: parent
            active: dashboardPopup.visible

            sourceComponent: Modules.MultiPanel {
                onCloseRequested: bar.dashboardOpen = false
            }

        }

    }

}
