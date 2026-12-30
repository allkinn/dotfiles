import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Services.Mpris

import "../../core"
import "../shared"

CyberBox {
    id: root
    Layout.fillWidth: true
    Layout.preferredHeight: 156
    Layout.minimumHeight: contents.implicitHeight + 2 * contentMargin
    contentMargin: 14
    accentLen: 14

    // Utamakan player yang sedang memutar lagu; fallback ke player pertama.
    readonly property var player: {
        const players = Mpris.players.values;
        if (!players || players.length === 0) return null;
        for (let i = 0; i < players.length; i++) {
            if (players[i].playbackState === MprisPlaybackState.Playing)
                return players[i];
        }
        return players[0];
    }

    readonly property bool isPlaying: player !== null
        && player.playbackState === MprisPlaybackState.Playing

    readonly property real progress: {
        if (!player || !player.length || player.length <= 0) return 0;
        return Math.min(Math.max(player.position / player.length, 0), 1);
    }

    Timer {
        interval: 500
        repeat: true
        running: root.isPlaying
        onTriggered: {
            if (root.player) root.player.positionChanged();
        }
    }

    function formatTime(seconds) {
        if (isNaN(seconds) || seconds <= 0) return "0:00";
        const m = Math.floor(seconds / 60);
        const s = Math.floor(seconds % 60);
        return m + ":" + (s < 10 ? "0" : "") + s;
    }

    ColumnLayout {
        id: contents
        anchors.fill: parent
        spacing: 7

        // Header dan garis horizontal tetap mengikuti gaya panel lain.
        PanelHeader {
            glyph: 0xF0386
            title: Theme.glass ? "Media" : "MPRIS PLAYER"

            Rectangle {
                Layout.preferredWidth: 10
                Layout.preferredHeight: 10
                radius: 8
                color: root.isPlaying ? Theme.statusGood : Theme.textMuted
                opacity: root.player ? 1 : 0.45
            }
        }

        // Area utama: informasi + progress di kiri, cover musik di kanan.
        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 16

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 5

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: root.player
                            ? (root.player.trackTitle || "Unknown track")
                            : "No media playing"
                        font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                        font.pixelSize: Theme.animeNight ? 14 : 12
                        font.bold: true
                        color: Theme.textMain
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.player
                            ? (root.player.trackArtist || "Unknown artist")
                            : "Start music to see details"
                        font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                        font.pixelSize: Theme.animeNight ? 12 : 10
                        color: Theme.textMuted
                        elide: Text.ElideRight
                        maximumLineCount: 1
                    }
                }

                // Progress lagu horizontal, berada di kolom kiri.
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 3

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.preferredHeight: Theme.glass ? 5 : 3
                        radius: height / 2
                        color: Theme.glass ? Theme.glassBorder : Theme.borderDark
                        clip: true

                        Rectangle {
                            width: parent.width * root.progress
                            height: parent.height
                            radius: height / 2
                            color: Theme.glass ? Theme.cyanGlow : Theme.cyan
                        }
                    }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: root.player
                                ? root.formatTime(root.player.position) : "0:00"
                            font.family: Theme.fontPrimary
                            font.pixelSize: 9
                            color: Theme.textMuted
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: root.player
                                ? root.formatTime(root.player.length) : "0:00"
                            font.family: Theme.fontPrimary
                            font.pixelSize: 9
                            color: Theme.textMuted
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.glass ? 12 : 8
                    Item { visible: Theme.glass; Layout.fillWidth: true }

                    HudButton {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        text: String.fromCodePoint(0xF049F) // shuffle
                        font.pixelSize: 24
                        tint: (root.player && root.player.shuffle)
                            ? Theme.cyan : Theme.textMuted
                        onClicked: {
                            if (root.player) root.player.shuffle = !root.player.shuffle;
                        }
                    }

                    HudButton {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        text: String.fromCodePoint(0xF04AE) // previous
                        font.pixelSize: 24
                        onClicked: {
                            if (root.player && root.player.canGoPrevious)
                                root.player.previous();
                        }
                    }

                    HudButton {
                        Layout.preferredWidth: Theme.glass ? 34 : 30
                        Layout.preferredHeight: Layout.preferredWidth
                        text: root.isPlaying
                            ? String.fromCodePoint(0xF03E4)
                            : String.fromCodePoint(0xF040A)
                        leftPadding: root.isPlaying ? 0 : 2
                        font.pixelSize: Theme.glass ? 22 : 24
                        tint: Theme.glass ? Theme.bgBase : Theme.cyan
                        Rectangle {
                            visible: Theme.glass
                            anchors.fill: parent
                            radius: height / 2
                            color: Theme.accent
                            border.color: Theme.glassBorder
                            z: -1
                        }
                        onClicked: {
                            if (root.player) root.player.togglePlaying();
                        }
                    }

                    HudButton {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        text: String.fromCodePoint(0xF04AD) // next
                        font.pixelSize: 24
                        onClicked: {
                            if (root.player && root.player.canGoNext)
                                root.player.next();
                        }
                    }

                    HudButton {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        text: String.fromCodePoint(0xF0456) // repeat
                        font.pixelSize: 24
                        tint: (root.player && root.player.loopState !== MprisLoopState.None)
                            ? Theme.cyan : Theme.textMuted
                        onClicked: {
                            if (!root.player) return;
                            if (root.player.loopState === MprisLoopState.None)
                                root.player.loopState = MprisLoopState.Playlist;
                            else
                                root.player.loopState = MprisLoopState.None;
                        }
                    }
                    Item { visible: Theme.glass; Layout.fillWidth: true }
                }
            }

            // Album art / ikon lagu di sisi kanan.
            Rectangle {
                id: artworkFrame
                Layout.preferredWidth: 78
                Layout.preferredHeight: 78
                Layout.alignment: Qt.AlignVCenter
                radius: Theme.animeNight ? Theme.cardRadius : Theme.glass ? 18 : 5
                color: Theme.glass ? Qt.rgba(1, 1, 1, 0.1) : Theme.bgBase
                border.color: Theme.glass ? Theme.glassBorder : root.isPlaying ? Theme.cyan : Theme.borderDark
                border.width: 1
                clip: true

                Image {
                    id: artwork
                    anchors.fill: parent
                    anchors.margins: 2
                    source: root.player && root.player.trackArtUrl
                        ? root.player.trackArtUrl : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: true
                    visible: status === Image.Ready && (!Theme.glass || GraphicsInfo.api === GraphicsInfo.Software)
                }

                Rectangle {
                    id: coverMask
                    anchors.fill: artwork
                    radius: artworkFrame.radius - 2
                    visible: false
                    layer.enabled: Theme.glass
                }

                MultiEffect {
                    visible: Theme.glass && GraphicsInfo.api !== GraphicsInfo.Software && artwork.status === Image.Ready
                    anchors.fill: artwork
                    source: artwork
                    maskEnabled: true
                    maskSource: coverMask
                    autoPaddingEnabled: false
                }

                Text {
                    anchors.centerIn: parent
                    text: String.fromCodePoint(0xF075A)
                    font.family: Theme.fontPrimary
                    font.pixelSize: 30
                    color: Theme.cyan
                    visible: artwork.status !== Image.Ready
                }

                // Aksen sudut kecil agar cover tetap terasa bagian dari HUD.
                Rectangle {
                    visible: !Theme.glass
                    anchors.left: parent.left
                    anchors.top: parent.top
                    width: 13
                    height: 2
                    color: Theme.cyan
                }
                Rectangle {
                    visible: !Theme.glass
                    anchors.left: parent.left
                    anchors.top: parent.top
                    width: 2
                    height: 13
                    color: Theme.cyan
                }
                Rectangle {
                    visible: !Theme.glass
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: 13
                    height: 2
                    color: Theme.cyan
                }
                Rectangle {
                    visible: !Theme.glass
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    width: 2
                    height: 13
                    color: Theme.cyan
                }
            }
        }
    }
}
