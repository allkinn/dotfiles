import QtQuick
import Quickshell.Hyprland
import Quickshell.Io
import "../../core"

Item {
    id: wsRoot

    property int workspaceCount: 10
    property int itemSize: 20
    property int itemSpacing: 8

    readonly property int slotWidth: itemSize + itemSpacing
    readonly property real pillWidth: itemSize + 6

    property int activeWorkspaceId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    property int activeIndex: Math.max(0, Math.min(activeWorkspaceId - 1, workspaceCount - 1))
    property int lastIndex: activeIndex
    property bool initialized: false

    implicitWidth: workspaceCount * slotWidth
    implicitHeight: itemSize
    width: implicitWidth
    height: implicitHeight

    function workspaceById(id) {
        var entries = Hyprland.workspaces ? Hyprland.workspaces.values : []
        if (!entries) return null
        for (var i = 0; i < entries.length; i++) {
            if (entries[i].id === id) return entries[i]
        }
        return null
    }

    function workspaceHasWindows(id) {
        var ws = workspaceById(id)
        if (!ws) return false
        if (ws.toplevels && ws.toplevels.values)
            return ws.toplevels.values.length > 0
        return false
    }

    function xForIndex(i) {
        return i * slotWidth + (slotWidth - pillWidth) / 2
    }

    function stretchToIndex(newIndex) {
        if (!initialized) {
            slider.x = xForIndex(newIndex)
            slider.width = pillWidth
            initialized = true
            lastIndex = newIndex
            return
        }
        if (newIndex === lastIndex) return

        stretchAnim.stop()
        settleAnim.stop()
        settleTimer.stop()
        slider.x = xForIndex(lastIndex)
        slider.width = pillWidth

        var fromX = xForIndex(lastIndex)
        var toX = xForIndex(newIndex)
        var left = Math.min(fromX, toX)
        var span = Math.abs(toX - fromX) + pillWidth

        stretchX.from = slider.x
        stretchX.to = left
        stretchW.from = slider.width
        stretchW.to = span
        settleX.from = left
        settleX.to = toX
        settleW.from = span
        settleW.to = pillWidth

        lastIndex = newIndex
        stretchAnim.start()
        settleTimer.start()
    }

    Component.onCompleted: stretchToIndex(activeIndex)
    onActiveIndexChanged: stretchToIndex(activeIndex)

    Rectangle {
        visible: Theme.animeNight && slider.visible
        anchors.centerIn: slider
        width: slider.width + 6
        height: slider.height + 4
        radius: height / 2
        color: Theme.withAlpha(Theme.accent, 0.14)
    }
    Rectangle {
        id: slider
        y: 0
        height: wsRoot.itemSize
        width: wsRoot.pillWidth
        radius: Theme.animeNight ? height / 2 : Theme.buttonRadius
        color: Theme.glass ? Theme.accent : Theme.cyan
        gradient: Theme.animeNight ? nightGradient : null
        opacity: 0.95
        visible: wsRoot.activeWorkspaceId >= 1 && wsRoot.activeWorkspaceId <= wsRoot.workspaceCount
        z: 0
    }

    Gradient {
        id: nightGradient
        orientation: Gradient.Horizontal
        GradientStop { position: 0; color: Qt.tint(Theme.cyan, "#80B3A1E8") }
        GradientStop { position: 1; color: Theme.accent }
    }

    ParallelAnimation {
        id: stretchAnim
        PropertyAnimation {
            id: stretchX
            target: slider
            property: "x"
            duration: Theme.animeNight ? 85 : 120
            easing.type: Easing.OutCubic
        }
        PropertyAnimation {
            id: stretchW
            target: slider
            property: "width"
            duration: Theme.animeNight ? 85 : 120
            easing.type: Easing.OutCubic
        }
    }

    ParallelAnimation {
        id: settleAnim
        PropertyAnimation {
            id: settleX
            target: slider
            property: "x"
            duration: Theme.animeNight ? 135 : 180
            easing.type: Easing.OutCubic
        }
        PropertyAnimation {
            id: settleW
            target: slider
            property: "width"
            duration: Theme.animeNight ? 135 : 180
            easing.type: Theme.animeNight ? Easing.OutCubic : Easing.OutBack
        }
    }

    Timer {
        id: settleTimer
        interval: Theme.animeNight ? 85 : 120
        onTriggered: settleAnim.start()
    }

    Row {
        x: 0
        y: 0
        width: wsRoot.width
        height: wsRoot.height
        spacing: 0
        z: 1

        Repeater {
            model: wsRoot.workspaceCount
            delegate: Item {
                width: wsRoot.slotWidth
                height: wsRoot.itemSize
                readonly property int wsId: Math.round(index) + 1
                readonly property bool isActive: wsRoot.activeWorkspaceId === wsId
                readonly property bool hasWindows: wsRoot.workspaceHasWindows(wsId)

                Rectangle {
                    visible: Theme.animeNight && isActive
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height + 1
                    width: 3; height: 3; radius: 1.5
                    color: Theme.accent
                }
                Text {
                    anchors.centerIn: parent
                    text: wsId === 10 ? "0" : wsId
                    color: isActive ? "#111111" : (hasWindows ? (Theme.animeNight ? Theme.accent : Theme.gold) : Theme.textMuted)
                    opacity: isActive ? 1.0 : (hasWindows ? 1 : 0.85)
                    font.family: Theme.animeNight ? "Noto Sans" : Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    font.bold: isActive
                    Behavior on color { ColorAnimation { duration: 140 } }
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                }
                MouseArea {
                    cursorShape: Qt.PointingHandCursor
                    anchors.fill: parent
                    onClicked: workspaceDispatch.running = true
                }
                Process {
                    id: workspaceDispatch
                    command: ["hyprctl", "dispatch", "hl.dsp.focus({ workspace = " + wsId + " })"]
                }
            }
        }
    }
}
