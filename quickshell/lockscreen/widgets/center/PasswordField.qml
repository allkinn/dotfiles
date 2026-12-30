import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Pam

import "../../core"
import "../shared"

Item {
    id: root

    // Can be scaled from shell.qml using uiScale.
    property real uiScale: 1.0
    property var lockRef
    property bool authenticating: false
    property bool showError: false
    readonly property color frameColor: showError ? Theme.statusCrit
        : passwordInput.activeFocus || authenticating ? Theme.cyanGlow : Theme.cyan

    implicitWidth: 480 * uiScale
    implicitHeight: 68 * uiScale
    Layout.preferredWidth: implicitWidth
    Layout.preferredHeight: implicitHeight

    PamContext {
        id: pam
        config: "login"

        onPamMessage: {
            if (pam.responseRequired)
                pam.respond(passwordInput.text)
        }

        onCompleted: (result) => {
            root.authenticating = false
            // if (result === PamResult.Success) {
            //     if (root.lockRef)
            //         root.lockRef.locked = false
            // } else {
            if (result === PamResult.Success) {
                console.log("[lock] PAM sukses -> unlock")
                if (root.lockRef) root.lockRef.locked = false
                Qt.quit()   // unlock dulu, baru keluar (pola contoh lockscreen resmi Quickshell)
            } else {
                root.showError = true
                passwordInput.clear()
                errorResetTimer.restart()
            }
        }

        onError: (error) => {
            root.authenticating = false
            root.showError = true
            passwordInput.clear()
            errorResetTimer.restart()
        }
    }

    // Soft outer glow; only changes state/color, no additional status text.
    Rectangle {
        visible: Theme.glass && !Theme.animeNight
        anchors.fill: bgRect
        anchors.margins: -4 * root.uiScale
        radius: bgRect.radius + 4 * root.uiScale
        color: "transparent"
        border.width: root.showError ? 1.5 * root.uiScale : 1 * root.uiScale
        border.color: root.showError
                     ? Qt.rgba(Theme.statusCrit.r, Theme.statusCrit.g, Theme.statusCrit.b, 0.36)
                     : (passwordInput.activeFocus
                        ? Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.26)
                        : Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.08))

        Behavior on border.color { ColorAnimation { duration: 180 } }
    }

    Item {
        id: bgRect
        anchors.fill: parent
        anchors.margins: 3 * root.uiScale
        readonly property real radius: Theme.animeNight ? Theme.cardRadius : height / 2

        Rectangle {
            visible: Theme.glass
            anchors.fill: parent
            radius: bgRect.radius
            color: Theme.bgPanel
            border.color: root.showError ? Theme.statusCrit
                          : passwordInput.activeFocus ? Theme.cyan : Theme.borderDark
            border.width: (passwordInput.activeFocus || root.showError ? 1.5 : 1) * root.uiScale
            Behavior on border.color { ColorAnimation { duration: 180 } }
            Behavior on border.width { NumberAnimation { duration: 140 } }
        }

        CyberBox {
            visible: !Theme.glass
            anchors.fill: parent
            contentMargin: 0
            bgColor: Theme.bgPanel
            accentColor: root.frameColor
            borderColor: Qt.rgba(root.frameColor.r, root.frameColor.g, root.frameColor.b,
                                 root.showError || passwordInput.activeFocus ? 0.85 : 0.5)
        }

        component GlassBadge: Rectangle {
            visible: Theme.glass
            anchors.fill: parent
            radius: width / 2
            antialiasing: true
            color: root.showError ? Qt.rgba(1, 0.20, 0.40, 0.10) : Qt.rgba(1, 1, 1, 0.05)
            border.width: 1
            border.color: root.showError
                          ? Qt.rgba(Theme.statusCrit.r, Theme.statusCrit.g, Theme.statusCrit.b, 0.4)
                          : Qt.rgba(1, 1, 1, 0.16)
        }

        Item {
            id: lockBadge
            anchors.left: parent.left
            anchors.leftMargin: (Theme.glass ? 20 : 14) * root.uiScale
            anchors.verticalCenter: parent.verticalCenter
            width: 32 * root.uiScale
            height: width
            GlassBadge {}
            Text {
                anchors.centerIn: parent
                text: String.fromCodePoint(0xF033E)
                font.family: Theme.fontPrimary
                font.pixelSize: 18 * root.uiScale
                color: Theme.glass ? (root.showError ? Theme.statusCrit : Theme.cyan) : root.frameColor

                Behavior on color { ColorAnimation { duration: 180 } }
            }
        }

        // Use Qt's native password mask: every typed character is rendered as a round dot.
        // The real password remains in TextInput.text for PAM, but is never shown onscreen.
        TextInput {
            id: passwordInput
            anchors.fill: parent
            anchors.leftMargin: (Theme.glass ? 64 : 53) * root.uiScale
            anchors.rightMargin: (Theme.glass ? 64 : 54) * root.uiScale
            verticalAlignment: TextInput.AlignVCenter
            horizontalAlignment: TextInput.AlignHCenter
            echoMode: TextInput.Password
            passwordCharacter: "●"
            color: root.showError ? Theme.statusCrit : Theme.cyanGlow
            selectionColor: Qt.rgba(Theme.cyan.r, Theme.cyan.g, Theme.cyan.b, 0.30)
            selectedTextColor: Theme.textMain
            font.family: Theme.fontPrimary
            font.pixelSize: 20 * root.uiScale
            font.letterSpacing: 8 * root.uiScale
            clip: true
            focus: true
            enabled: !root.authenticating
            selectByMouse: false
            activeFocusOnPress: true
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText

            Keys.onReturnPressed: root.tryUnlock()
            Keys.onEnterPressed: root.tryUnlock()
            Keys.onEscapePressed: passwordInput.clear()

            onTextChanged: {
                if (root.showError && text.length > 0)
                    root.showError = false
            }
        }

        // Subtle centered dot hint; entered password dots use the same centered axis.
        Text {
            anchors.centerIn: parent
            visible: passwordInput.text.length === 0
                     && !root.authenticating && !root.showError
            text: "••••••"
            color: Theme.textMuted
            opacity: Theme.glass ? 0.38 : 0.7
            font.family: Theme.fontPrimary
            font.pixelSize: 13 * root.uiScale
            font.letterSpacing: 2.2 * root.uiScale
        }

        // Minimal Enter affordance; no "ENTER", "RETRY", or PAM labels.
        Item {
            id: actionBadge
            anchors.right: parent.right
            anchors.rightMargin: lockBadge.anchors.leftMargin
            anchors.verticalCenter: parent.verticalCenter
            width: 32 * root.uiScale
            height: 32 * root.uiScale
            GlassBadge {}
            CyberBox {
                visible: !Theme.glass
                anchors.fill: parent
                contentMargin: 0
                cutSize: 5
                accentLen: 5
                bgColor: Theme.bgPanelHover
                borderColor: Theme.borderDark
                accentColor: root.frameColor
            }

            Text {
                anchors.centerIn: parent
                visible: !root.authenticating
                text: root.showError ? "!" : "↵"
                color: root.showError ? Theme.statusCrit : Theme.cyan
                font.family: Theme.fontPrimary
                font.pixelSize: 16 * root.uiScale
            }

            Item {
                id: spinner
                anchors.centerIn: parent
                width: 16 * root.uiScale
                height: 16 * root.uiScale
                visible: root.authenticating

                NumberAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 850
                    loops: Animation.Infinite
                    running: root.authenticating
                }

                Repeater {
                    model: 8
                    delegate: Rectangle {
                        required property int index
                        width: 2 * root.uiScale
                        height: 4 * root.uiScale
                        radius: 1 * root.uiScale
                        x: spinner.width / 2 - width / 2
                        y: 0
                        opacity: 1 - index * 0.09
                        color: Theme.cyan
                        transform: Rotation {
                            origin.x: 1 * root.uiScale
                            origin.y: spinner.height / 2
                            angle: index * 45
                        }
                    }
                }
            }
        }

        TapHandler {
            onTapped: passwordInput.forceActiveFocus()
        }
    }

    Timer {
        id: errorResetTimer
        interval: 2300
        onTriggered: root.showError = false
    }

    function tryUnlock() {
        if (passwordInput.text.length === 0 || root.authenticating)
            return

        root.authenticating = true
        root.showError = false

        if (!pam.start()) {
            root.authenticating = false
            root.showError = true
            errorResetTimer.restart()
        }
    }

    Component.onCompleted: passwordInput.forceActiveFocus()
}
