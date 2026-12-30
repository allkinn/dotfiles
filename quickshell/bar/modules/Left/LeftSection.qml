import ".." as Modules
import "../../core"
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

RowLayout {
    id: left

    property real room: 400
    readonly property var players: Mpris.players.values
    readonly property var playing: players.find(p => p.isPlaying) || null
    property var recent: null
    onPlayingChanged: if (playing) recent = playing
    readonly property var player: playing || (players.includes(recent) ? recent : players[0]) || null
    spacing: 10

    Modules.ArchButton {
    }

    Modules.SearchBar {
        visible: left.room >= 85
        Layout.preferredWidth: left.room >= 230 ? 112 : 36
    }

    Modules.DateWidget {
        visible: left.room >= 245 && !left.player
    }

    Item {
        visible: !!left.player && left.room >= 245
        Layout.preferredHeight: 30
        Layout.preferredWidth: Math.min(144, Math.max(60, left.room - 164))

        Text {
            anchors.fill: parent
            verticalAlignment: Text.AlignVCenter
            visible: !spectrum.active || !spectrum.item || !spectrum.item.levels.length
            text: left.player ? left.player.trackTitle || left.player.identity : ""
            textFormat: Text.PlainText
            elide: Text.ElideRight
            maximumLineCount: 1
            color: Theme.textMain
            font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
            font.pixelSize: 12
        }

        Loader {
            id: spectrum
            anchors.fill: parent
            active: parent.visible && !!left.playing
            sourceComponent: Item {
                id: visualizer
                property var levels: []
                Process {
                    id: cava
                    command: ["cava", "-p", Quickshell.shellPath("cava.conf")]
                    running: true
                    stdout: SplitParser {
                        onRead: line => visualizer.levels = line.split(";")
                    }
                    onExited: {
                        visualizer.levels = []
                        retry.start()
                    }
                }
                Timer {
                    id: retry
                    interval: 4000
                    onTriggered: cava.running = true
                }
                Row {
                    anchors.fill: parent
                    visible: visualizer.levels.length > 0
                    Repeater {
                        model: 24
                        delegate: Item {
                            required property int index
                            width: visualizer.width / 24
                            height: visualizer.height
                            Rectangle {
                                anchors.centerIn: parent
                                width: Math.max(1, parent.width - 2)
                                height: Theme.animeNight ? 1 + (Number(visualizer.levels[parent.index]) || 0) * 0.23
                                                         : 2 + (Number(visualizer.levels[parent.index]) || 0) * 0.26
                                radius: 1
                                color: Theme.animeNight
                                    ? Qt.tint(Theme.accent, Theme.withAlpha(Theme.statusCrit, parent.index / 23))
                                    : Theme.cyanGlow
                                Behavior on height { NumberAnimation { duration: 50 } }
                            }
                        }
                    }
                }
            }
        }

        MouseArea {
            cursorShape: Qt.PointingHandCursor
            id: controls

            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
            onClicked: (event) => {
                const p = left.player;
                if (!p)
                    return ;

                if (event.button === Qt.LeftButton)
                    p.togglePlaying();
                else if (event.button === Qt.RightButton)
                    p.next();
                else
                    p.previous();
            }
        }

    }

}
