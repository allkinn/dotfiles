import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "core"
import "modules/Shared"

PanelWindow {
    id: panel
    anchors { bottom: true }
    screen: Quickshell.screens.find(s => s.name === "eDP-1") || Quickshell.screens[0]
    implicitWidth: Math.round(screen.width * 0.5)
    implicitHeight: 335
    exclusionMode: ExclusionMode.Ignore
    visible: false
    color: "transparent"
    WlrLayershell.layer: WlrLayershell.Overlay
    WlrLayershell.namespace: "rara-overlay"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

    property bool typing: false
    property bool muted: false
    property bool busy: false
    property bool recording: false
    property bool speaking: false
    property string status: "Siap"
    property bool startPending: false
    property bool resumeCall: false
    property string actionId: ""
    property string actionDescription: ""

    function clearAction() {
        resumeCall=false
        actionId=""
        actionDescription=""
        actionTimeout.stop()
    }
    function respondToAction(approved) {
        if (!visible || busy || !actionId) return
        const identifier=actionId
        busy=resumeCall
        clearAction()
        engine.write(JSON.stringify({op:approved ? "confirm" : "dismiss", identifier:identifier})+"\n")
        status=approved ? "Memeriksa izin…" : "Aksi dibatalkan"
    }
    Timer {
        id: actionTimeout
        interval: 30000
        onTriggered: {
            panel.busy=panel.resumeCall
            panel.clearAction()
            panel.send("dismiss")
            panel.status="Konfirmasi kedaluwarsa"
        }
    }
    function send(op, text="") {
        if (!engine.running) { busy=false; status="Runa belum siap"; return }
        engine.write(JSON.stringify({op:op, text:text, value:muted})+"\n")
    }
    function listen() {
        if (busy || !visible || actionId) return
        typing=false
        busy=true
        status="Menyiapkan mikrofon…"
        send("listen")
    }
    function submit() {
        if (busy || actionId || !input.text.trim()) return
        busy=true
        send("text", input.text.trim())
        input.text=""
    }
    function openPanel() {
        visible=true
        if (!engine.running) engine.running=true
        if (busy) startPending=true
        else listen()
    }
    function closePanel() {
        startPending=false
        clearAction()
        visible=false
        send("cancel")
        send("new")
        recording=false
        speaking=false
        typing=false
        input.text=""
        messages.clear()
        status="Siap"
    }
    function addMessage(role, text) {
        messages.append({speaker:role,body:text})
        Qt.callLater(function(){list.positionViewAtEnd()})
    }
    IpcHandler {
        target: "rara"
        function toggle(): void { if (panel.visible) panel.closePanel(); else panel.openPanel() }
        function close(): void { panel.closePanel() }
        function preview(): void { panel.visible=true }
        function state(): string { return panel.visible ? panel.status : "Tertutup" }
    }
    ListModel { id: messages }
    Process {
        id: engine
        command: ["/home/allkinn/.local/share/codex-voice/venv/bin/python","-B","-u",Quickshell.shellPath("core.py")]
        running: true
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                let event
                try { event=JSON.parse(line) } catch(e) { return }
                if ((!panel.visible || panel.startPending) && event.kind!=="idle") return
                panel.recording=event.kind==="recording"
                panel.speaking=event.kind==="speaking"
                if (event.kind==="confirm") {
                    panel.resumeCall=event.resume===true
                    panel.actionId=event.identifier
                    panel.actionDescription=event.text
                    panel.status="Menunggu konfirmasi"
                    actionTimeout.restart()
                } else if (event.kind==="user") panel.addMessage("KAMU",event.text)
                else if (event.kind==="reply") {
                    panel.addMessage("RUNA",event.text)
                    if (!panel.busy) panel.status="Siap"
                }
                else if (event.kind==="idle") {
                    panel.busy=false
                    if (panel.status==="Menjawab…" || panel.status==="Menyiapkan jawaban…" || !panel.visible) panel.status="Siap"
                    if (panel.startPending) { panel.startPending=false; Qt.callLater(panel.listen) }
                } else if (event.kind==="error") {
                    panel.status=event.text
                    panel.addMessage("SISTEM",event.text)
                } else panel.status=event.text
            }
        }
        onExited: {
            panel.clearAction()
            panel.status="Runa berhenti. Buka ulang panel."
            panel.busy=false
            panel.recording=false
            panel.speaking=false
            panel.startPending=false
        }
    }
    component Label: Text {
        color: Theme.textMain
        font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
        font.pixelSize: Theme.animeNight ? 14 : 12
        textFormat: Text.PlainText
    }
    component ButtonBox: Button {
        id: button
        property bool accent: false
        implicitHeight: 34
        implicitWidth: Math.max(38, caption.implicitWidth+22)
        contentItem: Label {
            id: caption
            text: button.text
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
            color: button.accent ? Theme.cyanGlow : Theme.textSecondary
        }
        background: CyberBox {
            contentMargin: 0; cutSize: 6; accentLen: 5
            bgColor: Theme.animeNight ? (button.accent || button.down ? Theme.withAlpha(Theme.accent, 0.25) : Theme.bgCard)
                                 : Theme.glass ? Theme.withAlpha(button.accent || button.down ? Theme.accent : Theme.bgBase, 0.32)
                                 : button.accent || button.down ? "#103447" : "#07101b"
            borderColor: button.hovered ? Theme.cyan : Theme.glass ? Theme.glassBorder : "#14506a"
            accentColor: button.accent ? Theme.cyan : "#24647c"
        }
    }
    CyberBox {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: panel.closePanel()
        anchors.bottomMargin: 10
        cutSize: 14; accentLen: 30; contentMargin: 0
        bgColor: Theme.glass ? Theme.withAlpha(Theme.bgBase, Theme.animeNight ? Theme.panelOpacity : 0.52) : "#ef040b12"
        borderColor: Theme.glass ? Theme.glassBorder : "#14506a"
        opacity: !Theme.animeNight || panel.visible ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Label { text: "✦  RUNA"; font.bold: true; font.letterSpacing: 1.5; color: Theme.cyan }
                Row {
                    visible: Theme.animeNight
                    spacing: 3
                    Layout.preferredHeight: 22
                    Repeater {
                        model: [5, 10, 16, 9, 20, 12, 17, 8, 5]
                        delegate: Rectangle {
                            id: wave
                            required property int index
                            required property int modelData
                            anchors.verticalCenter: parent.verticalCenter
                            width: 3
                            height: modelData
                            radius: width / 2
                            color: index < 4 ? Theme.cyan : Theme.accent
                            opacity: panel.recording || panel.speaking ? 1 : 0.55
                            SequentialAnimation on scale {
                                running: Theme.animeNight && panel.visible && (panel.recording || panel.speaking)
                                loops: Animation.Infinite
                                NumberAnimation { to: 0.45; duration: 190 + index * 12; easing.type: Easing.InOutSine }
                                NumberAnimation { to: 1; duration: 220 + index * 9; easing.type: Easing.InOutSine }
                                onStopped: wave.scale = 1
                            }
                        }
                    }
                }
                Label {
                    text: (panel.recording ? "●  " : "") + panel.status
                    color: panel.recording ? Theme.danger : Theme.animeNight ? Theme.textMain : Theme.textSecondary
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                ButtonBox {
                    text: "Percakapan baru"

                    enabled: !panel.busy
                    onClicked: { panel.clearAction(); panel.send("new"); messages.clear(); panel.listen() }
                }
                ButtonBox { text: "Tutup sesi"; onClicked: panel.closePanel() }
            }
            Rectangle {

                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.glass ? Theme.cardRadius : 0
                color: Theme.animeNight ? Theme.bgPanel : Theme.glass ? Theme.withAlpha(Theme.bgPanelHover, 0.4) : "#081521"
                border.color: Theme.glass ? Theme.glassBorder : "#14506a"
                ListView {
                    id: list
                    anchors.fill: parent; anchors.margins: 10
                    clip: true; spacing: 10; model: messages
                    boundsBehavior: Flickable.StopAtBounds
                    ScrollBar.vertical: ScrollBar {}
                    Label {
                        visible: list.count===0
                        anchors.centerIn: parent
                        text: "Coba bilang “Cek jadwal” atau “Jam berapa”."
                        color: Theme.textSecondary
                    }
                    delegate: Column {
                        required property string speaker
                        required property string body
                        width: list.width - 12
                        spacing: 3
                        Label { text: speaker; color: speaker==="RUNA" ? Theme.cyan : Theme.textSecondary; font.bold: true; font.pixelSize: Theme.animeNight ? 12 : 10 }
                        Label { width: parent.width; text: body; wrapMode: Text.Wrap; lineHeight: 1.2 }
                    }
                }
            }
            RowLayout {
                visible: !!panel.actionId
                Layout.fillWidth: true
                Label { text:panel.actionDescription; Layout.fillWidth:true; wrapMode: Text.Wrap }
                ButtonBox { text:"Batal"; enabled:!panel.busy; onClicked:panel.respondToAction(false) }
                ButtonBox { text:"Konfirmasi"; accent:true; enabled:!panel.busy; onClicked:panel.respondToAction(true) }
            }
            RowLayout {
                visible: !panel.actionId
                Layout.fillWidth: true
                ButtonBox {
                    text: panel.recording ? "■  Akhiri ucapan" : panel.speaking ? "Nyela" : panel.busy ? "Batalkan" : "●  Bicara"
                    accent: true
                    onClicked: {
                        if (panel.recording) panel.send("finish")
                        else if (panel.speaking) panel.send("interrupt")
                        else if (panel.busy) panel.send("cancel")
                        else panel.listen()
                    }
                }
                ButtonBox {
                    text: panel.typing ? "Tutup ketik" : "Ketik pesan"
                    enabled: !panel.busy
                    onClicked: { panel.typing=!panel.typing; if(panel.typing) input.forceActiveFocus() }
                }
                ButtonBox {
                    text: panel.muted ? "Suara mati" : "Suara aktif"
                    onClicked: { panel.muted=!panel.muted; panel.send("mute") }
                }
                Item { Layout.fillWidth: true }
            }
            RowLayout {
                visible: panel.typing && !panel.actionId
                Layout.fillWidth: true
                TextField {
                    id: input
                    Layout.fillWidth: true
                    implicitHeight: 40
                    placeholderText: "Tulis pesan untuk Runa…"
                    color: Theme.textMain
                    placeholderTextColor: Theme.textMuted
                    font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                    font.pixelSize: Theme.animeNight ? 14 : 12
                    selectByMouse: true
                    onAccepted: panel.submit()
                    background: CyberBox {
                        contentMargin: 0; cutSize: 5; accentLen: 5
                        bgColor: Theme.glass ? Theme.withAlpha(Theme.bgBase, 0.42) : "#07101b"
                        borderColor: input.activeFocus ? Theme.cyan : Theme.glass ? Theme.glassBorder : "#14506a"
                    }
                }
                ButtonBox { text: "Kirim"; accent: true; enabled: !panel.busy && input.text.trim().length > 0; onClicked: panel.submit() }
            }
        }
    }
}
