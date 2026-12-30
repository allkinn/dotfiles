import QtQuick

import "../../core"

// Baris terminal kecil di kiri bawah: pesan acak + efek ketik + kursor berkedip.
Row {
    id: root

    readonly property var messages: [
        "keep going, kinnzy.",
        "pelan-pelan, yang penting jalan.",
        "jangan lupa napas, bos.",
        "fokus dulu, notif belakangan.",
        "sedikit lagi, gas terus.",
        "lo udah sejauh ini, lanjut.",
        "kalem, satu-satu beres.",
        "stay sharp, stay curious.",
        "system ready. lu juga harus ready.",
        "alamakkk, tugas lu numpuk ege, buru kelarinnn!",
        "satu langkah kecil tetap progress.",
        "jangan overthinking, jalanin dulu.",
        "hydrate dulu, baru lanjut.",
        "hari ini bikin satu hal beres.",
        "mode fokus: ON."
    ]

    property string message: ""
    property int typed: 0

    function pickRandomMessage() {
        if (messages.length === 0)
            return

        message = messages[Math.floor(Math.random() * messages.length)]
        typed = 0
    }

    Component.onCompleted: pickRandomMessage()

    spacing: 8

    Text {
        text: ">"
        font.family: Theme.fontPrimary
        font.pixelSize: Theme.fontBase
        color: Theme.cyan
    }

    Row {
        spacing: 0

        Text {
            text: root.message.substring(0, root.typed)
            font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
            font.pixelSize: Theme.fontBase
            color: Theme.textMain
        }

        Text {
            id: cursor
            text: "_"
            font.family: Theme.fontPrimary
            font.pixelSize: Theme.fontBase
            color: Theme.cyan

            SequentialAnimation on opacity {
                loops: Animation.Infinite
                NumberAnimation { to: 0; duration: 1; }
                PauseAnimation { duration: 500 }
                NumberAnimation { to: 1; duration: 1; }
                PauseAnimation { duration: 500 }
            }
        }
    }

    Timer {
        interval: 70
        running: root.typed < root.message.length
        repeat: true
        onTriggered: root.typed++
    }
}
