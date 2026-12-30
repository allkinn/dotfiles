import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

import "core"
import "widgets/left"
import "widgets/center"
import "widgets/right"

ShellRoot {
    Connections {
        target: Qt.application
        function onAboutToQuit() { console.log("[lock] aboutToQuit: mulai teardown") }
    }

    Process {
        id: watchdog
        command: ["sh", "-c", "P=$PPID; ( sleep 3; case \"$(cat /proc/$P/comm 2>/dev/null)\" in qs|quickshell) kill -9 $P;; esac ) >/dev/null 2>&1 &"]
    }

    Timer {
        id: quitTimer
        interval: 200
        onTriggered: Qt.quit()
    }

    WlSessionLock {
        id: lock
        locked: true
        onLockedChanged: {
            // if (!locked) {
            //     Qt.quit()
            // }
            console.log("[lock] onLockedChanged, locked =", locked)
            if (!locked) {
                watchdog.running = true   // hapus dua baris ini kalau lu nggak pakai watchdog
                quitTimer.start()
            }
        }

        WlSessionLockSurface {
            id: surface

            Item {
                id: scene
                anchors.fill: parent

                // Satuan skala: desain dibuat untuk tinggi 1080px
                readonly property real u: height / 1080

                // true = pakai wallpaper blur (~/.cache/current_wallpaper) di balik HUD
                property bool useWallpaper: true

                // ================= 1. BACKGROUND =================
                HudBackground {
                    anchors.fill: parent
                    accent: Theme.cyan
                    bgTop: Theme.bgBase
                    focusY: scene.height * 0.42
                }

                Loader {
                    anchors.fill: parent
                    active: scene.useWallpaper
                    sourceComponent: Item {
                        Image {
                            id: bg
                            anchors.fill: parent
                            source: "file://" + Quickshell.env("HOME") + "/.cache/current_wallpaper"
                            fillMode: Image.PreserveAspectCrop
                            visible: false
                        }
                        MultiEffect {
                            anchors.fill: parent
                            source: bg
                            blurEnabled: true
                            blur: Theme.animeNight ? 0.34 : 0.85
                            blurMax: 64
                            brightness: Theme.glass ? -0.16 : -0.3
                            saturation: Theme.glass ? -0.2 : -0.6
                            opacity: Theme.animeNight ? 0.88 : Theme.glass ? 0.72 : 0.35
                        }
                    }
                }

                // ================= 2. KOLOM KIRI (SYSTEM & MEDIA) =================
                ColumnLayout {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 56 * scene.u
                    anchors.topMargin: 108 * scene.u
                    anchors.bottomMargin: 130 * scene.u
                    width: 476 * scene.u
                    spacing: 24 * scene.u

                    SystemInfo {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 275 * scene.u
                    }

                    MprisPlayer {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 180 * scene.u
                    }

                    // Cava mengisi sisa tinggi kolom, jadi bawahnya sejajar kolom kanan
                    CavaVisualizer {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }

                // ================= 3. KOLOM TENGAH (WAKTU & AUTENTIKASI) =================
                ColumnLayout {
                    id: centerColumn
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -20 * scene.u
                    width: 600 * scene.u
                    spacing: 40 * scene.u

                    HudClock {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 420 * scene.u
                        uiScale: scene.u
                        use24Hour: Theme.glass
                        transform: Translate { y: Theme.glass ? -90 : 20 * scene.u }
                    }

                    UserAvatar {
                        id: profile
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 340 * scene.u
                        Layout.preferredHeight: (Theme.glass ? 244 : 122) * scene.u
                        transform: Translate { y: Theme.glass ? 0 : 170 * scene.u }
                        uiScale: scene.u
                        avatarPath: "file:///usr/share/sddm/faces/allkinn.face.icon"
                    }

                    Item {
                        id: animationSlot
                        visible: !Theme.glass
                        Layout.preferredHeight: 360 * scene.u
                    }

                    PasswordField {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 480 * scene.u
                        uiScale: Theme.glass ? scene.u : 1
                        transform: Translate { y: Theme.glass ? 140 : -14 * scene.u }
                        lockRef: lock
                    }
                }

                LoopAnimation {
                    readonly property Item target: Theme.glass ? profile : animationSlot
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.horizontalCenterOffset: (Theme.glass ? 204 : 190) * scene.u
                    y: centerColumn.y + target.y + (target.height - height) / 2
                        + (Theme.glass ? 220 : 120) * scene.u
                }

                // ================= 4. KOLOM KANAN (STATS & NOTIF) =================
                ColumnLayout {
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.rightMargin: 56 * scene.u
                    anchors.topMargin: 108 * scene.u
                    anchors.bottomMargin: 130 * scene.u
                    width: 476 * scene.u
                    spacing: 24 * scene.u

                    NetworkStatus {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 216 * scene.u
                    }

                    SystemUsage {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 220 * scene.u
                    }

                    Notifications {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                    }
                }

                // ================= 5. FOOTER =================
                Footer {
                    x: scene.width * 0.027 + 4
                    y: scene.height * 0.919 - height / 2
                }
            }
        }
    }
}
