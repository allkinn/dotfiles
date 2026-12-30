import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "core"

TextField {
    id: fieldInput
    property string slot: ""
    property string saved: ""
    signal timeEdited(string value)

    text: saved
    inputMask: slot ? "99:99" : ""
    onSavedChanged: if (slot && !activeFocus) text = saved
    onEditingFinished: {
        if (!slot || text === saved) return
        if (/^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(text)) timeEdited(text)
        else text = saved
    }

    Layout.preferredWidth: 84
    implicitHeight: 36
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    font.family: Theme.fontPrimary
    font.pixelSize: 14
    color: Theme.textMain
    placeholderTextColor: Theme.textMuted
    background: Rectangle {
        radius: Theme.glass ? 10 : 3
        color: Theme.glass ? Theme.withAlpha(Theme.bgBase, 0.48) : "#07101b"
        border.color: fieldInput.activeFocus ? Theme.cyan : Theme.glass ? Theme.glassBorder : Theme.borderDark
    }
}
