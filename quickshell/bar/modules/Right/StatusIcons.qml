import "../../core"
import QtQuick
import QtQuick.Layouts
import Quickshell.Io
import Quickshell
import Quickshell.Networking
import Quickshell.Bluetooth
import ".." as Modules
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower

Rectangle {
    id: cluster

    property var panelWindow: null
    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool wifiConnected: !!wifi && wifi.connected
    readonly property bool bluetoothPowered: !!adapter && adapter.enabled
    property string popupMode: ""
    property bool trayExpanded: false
    property var audioSink: Pipewire.defaultAudioSink

    implicitWidth: row.implicitWidth + 24
    implicitHeight: 36
    radius: Theme.buttonRadius
    color: Theme.glass ? Theme.withAlpha(Theme.bgBase, 0.24) : Qt.rgba(0, 0, 0, 0.2)
    border.width: 1
    border.color: Theme.glass ? Theme.glassBorder : Theme.withAlpha(Theme.gold, 0.22)

    PwObjectTracker {
        objects: cluster.audioSink ? [cluster.audioSink] : []
    }

    PopupWindow {
        id: popup
        anchor.window: cluster.panelWindow
        // Tepi CyberBox berada 1 px di dalam popup.
        anchor.rect.x: cluster.panelWindow ? Math.max(0, cluster.panelWindow.width - Theme.barMargin - implicitWidth + 1) : 0
        anchor.rect.y: cluster.panelWindow ? cluster.panelWindow.height : 0
        implicitWidth: 400
        implicitHeight: Math.min(cluster.popupMode === "battery" ? 514 : 490, cluster.panelWindow ? cluster.panelWindow.screen.height - 80 : 550)
        color: "transparent"
        grabFocus: true
        visible: cluster.popupMode !== ""
        onVisibleChanged: if (!visible) cluster.popupMode = ""
        Loader {
            anchors.fill: parent
            active: popup.visible && cluster.popupMode === "battery"
            sourceComponent: Modules.BatteryPanel { onCloseRequested: cluster.popupMode = "" }
        }
        Loader {
            anchors.fill: parent
            active: popup.visible && (cluster.popupMode === "wifi" || cluster.popupMode === "bt")
            sourceComponent: Modules.RadioPanel {
                bluetooth: cluster.popupMode === "bt"
                adapter: cluster.adapter
                wifi: cluster.wifi
                onCloseRequested: cluster.popupMode = ""
            }
        }
    }

    Process {
        id: audioMixer

        command: ["pavucontrol"]
    }

    RowLayout {
        id: row

        anchors.centerIn: parent
        spacing: 9

        component Divider: Rectangle {
            implicitWidth: 1
            implicitHeight: Theme.animeNight ? 18 : 14
            color: Theme.animeNight ? Theme.withAlpha(Theme.textSecondary, 0.24)
                 : Theme.glass ? Theme.withAlpha(Theme.textMain, 0.22) : Theme.withAlpha(Theme.cyan, 0.30)
        }

        Text {
            text: "\uf1eb"
            font.family: Theme.iconFontFamily
            font.pixelSize: 12
            color: cluster.wifiConnected ? (Theme.glass ? Theme.accent : Theme.textPrimary) : Theme.textMuted
            Modules.NightHover {}

            MouseArea {
                cursorShape: Qt.PointingHandCursor
                id: wifiMouse

                anchors.fill: parent
                anchors.margins: -7
                onClicked: cluster.popupMode = cluster.popupMode === "wifi" ? "" : "wifi"
            }

        }

        Divider {}

        Text {
            text: "\uf294"
            font.family: Theme.iconFontFamily
            font.pixelSize: 12
            color: cluster.bluetoothPowered ? (Theme.glass ? Theme.accent : Theme.textPrimary) : Theme.textMuted
            Modules.NightHover {}

            MouseArea {
                cursorShape: Qt.PointingHandCursor
                id: bluetoothMouse

                anchors.fill: parent
                anchors.margins: -7
                onClicked: cluster.popupMode = cluster.popupMode === "bt" ? "" : "bt"
            }

        }

        Divider {}

        Text {
            id: light
            property int percent: -1
            property int pending: 0
            text: "\uf185  " + (percent < 0 ? "—" : percent + "%")
            color: Theme.animeNight ? Theme.textSecondary : Theme.textPrimary
            Modules.NightHover {}
            font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
            font.pixelSize: 12

            function refresh() {
                if (brightness.running) return
                const args = ["brightnessctl", "-c", "backlight", "-e4", "-n2", "-m"]
                if (pending) {
                    args.push("set", Math.max(5, Math.min(100, percent + pending)) + "%")
                    pending = 0
                }
                brightness.command = args
                brightness.running = true
            }
            Process {
                id: brightness
                stdout: SplitParser {
                    onRead: line => {
                        const value = parseInt(line.split(",")[3])
                        if (!isNaN(value)) light.percent = value
                    }
                }
                onExited: code => {
                    if (code !== 0) light.percent = -1
                    if (light.pending && light.percent >= 0) Qt.callLater(light.refresh)
                }
            }
            Timer {
                interval: 2000
                repeat: true
                running: true
                triggeredOnStart: true
                onTriggered: light.refresh()
            }
            MouseArea {
                cursorShape: Qt.PointingHandCursor
                anchors.fill: parent
                anchors.topMargin: -8
                anchors.bottomMargin: -8
                onWheel: wheel => {
                    if (light.percent < 0 || !wheel.angleDelta.y) return
                    light.pending += Math.sign(wheel.angleDelta.y) * 5
                    light.refresh()
                }
            }
        }

        Divider {}

        Text {
            id: volumeIcon

            property bool muted: !cluster.audioSink || !cluster.audioSink.audio || cluster.audioSink.audio.muted

            text: muted ? "\uf026  MUTE" : "\uf028  " + Math.round(cluster.audioSink.audio.volume * 100) + "%"
            font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
            font.pixelSize: 12
            color: muted ? Theme.textMuted : Theme.animeNight ? Theme.accent : Theme.textPrimary
            Modules.NightHover {}

            MouseArea {
                cursorShape: Qt.PointingHandCursor
                id: volumeMouse

                anchors.topMargin: -7
                anchors.bottomMargin: -7
                onWheel: (wheel) => {
                    const audio = cluster.audioSink && cluster.audioSink.audio;
                    if (audio && wheel.angleDelta.y)
                        audio.volume = Math.max(0, Math.min(1, audio.volume + Math.sign(wheel.angleDelta.y) * 0.05));

                }
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: (mouse) => {
                    if (mouse.button === Qt.RightButton)
                        audioMixer.running = true;
                    else if (cluster.audioSink && cluster.audioSink.audio)
                        cluster.audioSink.audio.muted = !cluster.audioSink.audio.muted;
                    else
                        audioMixer.running = true;
                }
            }

        }

        Divider { visible: battery.visible }
        Item {
            id: battery
            visible: !!UPower.displayDevice && UPower.displayDevice.isLaptopBattery
            implicitWidth: batteryRow.implicitWidth
            implicitHeight: 32
            Modules.NightHover {}
            Row {
                id: batteryRow
                anchors.centerIn: parent
                spacing: 5
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    id: cellIcon
                    readonly property int pct: Battery.pct
                    text: pct >= 90 ? "\uf240" : pct >= 60 ? "\uf241" : pct >= 35 ? "\uf242" : pct >= 10 ? "\uf243" : "\uf244"
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 13
                    color: Theme.animeNight && Battery.pct > 20 ? Theme.statusGood : Battery.accent
                    SequentialAnimation on opacity {
                        running: Battery.draining && Battery.pct <= 10
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.38; duration: 800 }
                        NumberAnimation { to: 1; duration: 800 }
                        onStopped: cellIcon.opacity = 1
                    }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Battery.pct + "%"
                    font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                    color: cellIcon.color
                }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: cluster.popupMode = cluster.popupMode === "battery" ? "" : "battery"
            }
        }

        Divider { visible: moreBtn.visible }
        Rectangle {
            id: moreBtn

            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            radius: 10
            color: "transparent"
            visible: SystemTray.items && SystemTray.items.values && SystemTray.items.values.length > 0
            Modules.NightHover {}

            Text {
                anchors.centerIn: parent
                text: cluster.trayExpanded ? "\uf00d" : "\uf141"
                font.family: Theme.iconFontFamily
                font.pixelSize: 11
                color: Theme.textSecondary
            }

            MouseArea {
                cursorShape: Qt.PointingHandCursor
                id: moreArea

                anchors.fill: parent
                onClicked: cluster.trayExpanded = !cluster.trayExpanded
            }

        }

        Repeater {
            model: SystemTray.items

            delegate: Item {
                id: trayEntry

                required property var modelData

                visible: cluster.trayExpanded
                Layout.preferredWidth: 18
                Layout.preferredHeight: 20

                Image {
                    anchors.centerIn: parent
                    width: 17
                    height: 17
                    source: trayEntry.modelData.icon
                    sourceSize.width: 36
                    sourceSize.height: 36
                    fillMode: Image.PreserveAspectFit
                    smooth: true
                }

                MouseArea {
                    cursorShape: Qt.PointingHandCursor
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: (mouse) => {
                        const item = trayEntry.modelData;
                        if (mouse.button === Qt.MiddleButton) {
                            item.secondaryActivate();
                        } else if ((mouse.button === Qt.RightButton || item.onlyMenu) && item.hasMenu && cluster.panelWindow) {
                            const point = trayEntry.mapToItem(null, 0, trayEntry.height);
                            item.display(cluster.panelWindow, Math.round(point.x), Math.round(point.y));
                        } else {
                            item.activate();
                        }
                    }
                }

            }

        }

    }

}
