import QtQuick
import QtQuick.Layouts

import "../../core"

// Header seragam semua panel: ikon + judul + (slot kanan) + garis pemisah.
// Anak yang ditaruh di dalam PanelHeader { ... } otomatis masuk ke sisi kanan.
ColumnLayout {
    id: root

    property int glyph: 0          // codepoint Nerd Font, mis. 0xF048B
    property string title: ""
    default property alias trailing: trailingRow.data

    Layout.fillWidth: true
    spacing: 8

    RowLayout {
        Layout.fillWidth: true
        spacing: 12

        Text {
            visible: root.glyph > 0
            text: root.glyph > 0 ? String.fromCodePoint(root.glyph) : ""
            font.family: Theme.fontPrimary
            font.pixelSize: Theme.fontTitle
            color: Theme.cyan
        }

        Text {
            text: root.title
            font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
            font.weight: Theme.animeNight ? Font.DemiBold : Font.Normal
            font.pixelSize: Theme.fontBase
            font.letterSpacing: Theme.glass ? 0.5 : 2
            color: Theme.animeNight ? Theme.textMain : Theme.cyan
        }

        Item { Layout.fillWidth: true }

        RowLayout {
            id: trailingRow
            spacing: 6
        }
    }

    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 1
        color: Theme.glass ? Theme.glassBorder : Theme.borderDark
    }
}
