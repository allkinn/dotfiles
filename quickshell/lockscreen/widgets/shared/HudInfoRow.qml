import QtQuick
import QtQuick.Layouts

import "../../core"

RowLayout {
    id: row

    property string label: ""
    property string value: ""
    property color labelColor: Theme.textMuted
    property int labelWidth: 110
    property int valueAlignment: Text.AlignLeft

    Layout.fillWidth: true
    spacing: 12

    Text {
        Layout.preferredWidth: row.labelWidth
        text: row.label
        font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
        font.pixelSize: Theme.fontSmall
        color: row.labelColor
    }

    Text {
        Layout.fillWidth: true
        horizontalAlignment: row.valueAlignment
        text: row.value
        elide: Text.ElideRight
        font.family: Theme.fontPrimary
        font.pixelSize: Theme.fontBase
        color: Theme.textMain
    }
}
