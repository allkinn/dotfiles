import QtQuick
import Quickshell.Wayland
import "../../core"

Text {
    id: pathText

    property var activeToplevel: ToplevelManager.activeToplevel

    text: activeToplevel ? (activeToplevel.title || activeToplevel.appId || "Desktop") : "Desktop"
    elide: Text.ElideMiddle
    horizontalAlignment: Text.AlignHCenter
    // Fixed width, not derived from implicitWidth — that was the bug.
    // A width based on text length changes with every window switch, which
    // shifts CenterSection's layout since its own width is computed from
    // this. Change the number to taste, but keep it a constant.
    width: 316
    textFormat: Text.PlainText
    maximumLineCount: 1

    color: Theme.textSecondary
    font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
    font.pixelSize: Theme.fontSizeSmall
}
