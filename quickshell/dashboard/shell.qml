import QtQuick
import QtQuick.Effects
import Quickshell.Io
import Quickshell.Services.Pipewire
import Quickshell
import Quickshell.Wayland
import "modules/Shared"
import "core"

PanelWindow {
    id: dash

    // Keep the surface mapped until its closing animation finishes.
    property bool expanded: true
    property real revealProgress: 1
    function setExpanded(value: bool): void {
        if (expanded === value) return;
        revealAnimation.stop();
        expanded = value;
        if (value) visible = true;
        revealAnimation.from = revealProgress;
        revealAnimation.to = value ? 1 : 0;
        revealAnimation.duration = Theme.animeNight ? (value ? 220 : 190) : (value ? 340 : 260);
        revealAnimation.start();
    }
    NumberAnimation {
        id: revealAnimation
        target: dash
        property: "revealProgress"
        easing.type: Easing.OutCubic
        onFinished: {
            if (!dash.expanded) {
                dash.visible = false;
                dash.page = ""; dash.rows = [];
            }
        }
    }
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    property string page: ""
    property bool fromSettings: false
    readonly property bool settingsOpen: expanded && (page === "settings" || fromSettings)
    FileView {
        id: settingsState
        path: Quickshell.env("XDG_RUNTIME_DIR") + "/quickshell-settings.state"
        printErrors: false
        blockWrites: true
        atomicWrites: true
    }
    onSettingsOpenChanged: settingsState.setText(settingsOpen ? "open" : "closed")
    readonly property var settingsEntries: [
        {name: "Layar", detail: "Resolusi dan skala", icon: "\uf108", target: "display"},
        {name: "Hyprland", detail: "Animasi, blur, sudut dan jarak", icon: "\uf1de", target: "tweaks"},
        {name: "Tema", detail: "Warna desktop dan terminal", icon: "\uf1fc", target: "themes"},
        {name: "Wallpaper", detail: "Desktop dan layar kunci", icon: "\uf03e", target: "gallery"},
        {name: "Audio", detail: "Perangkat keluaran utama", icon: "\uf028", target: "outputs"},
        {name: "Jangan Ganggu", detail: "Bisukan notifikasi", icon: "\uf0f3", target: "dnd"}
    ]
    property var rows: []
    property var info: ({})
    property int refreshCount: 0
    property string feedback: ""
    property bool dnd: false
    property bool working: false
    property int version: 0
    readonly property string script: Quickshell.shellPath("scripts/desktop.py")
    readonly property var outputs: Pipewire.nodes.values.filter(n => !!n.audio && n.isSink && !n.isStream)
    readonly property var streams: visible ? Pipewire.nodes.values.filter(n => !!n.audio && n.isSink && n.isStream) : []
    readonly property var apps: {
        const grouped = []
        for (const node of streams) {
            const name = node.properties["application.name"] || node.description || node.name
            const app = grouped.find(item => item.name === name)
            if (app) app.nodes.push(node)
            else grouped.push({ name: name, nodes: [node] })
        }
        return grouped
    }
    readonly property var sink: Pipewire.defaultAudioSink
    PwObjectTracker { objects: dash.outputs.concat(dash.streams) }

    function hide() {
        setExpanded(false)
    }
    function toggle() {
        if (expanded) hide()
        else setExpanded(true)
    }
    function notify(message) {
        Quickshell.execDetached(["notify-send", "-a", "Dashboard", "Dashboard", message])
    }
    IpcHandler {
        target: "dashboard"
        function toggle(): void { dash.toggle() }
        function close(): void { dash.hide() }
        function open(): void { dash.setExpanded(true) }
        function settings(): void {
            if (dash.settingsOpen) {
                dash.hide()
                return
            }
            dash.setExpanded(true)
            dash.view("settings")
            scene.forceActiveFocus()
        }
        function state(): string { return dash.expanded ? "open" : "closed" }
    }

    component Job: Process {
        id: job
        property var callback
        property var payload
        stdout: StdioCollector {
            onStreamFinished: {
                try { job.payload = JSON.parse(text) }
                catch (e) { job.payload = {error:"Output"} }
            }
        }
        onExited: code => {
            const result = job.payload
            if (code || result?.error) dash.notify("Aksi gagal: " + (result?.error || job.command[2]))
            if (callback) callback(code || result?.error ? null : result)
            destroy()
        }
    }
    Component { id: jobs; Job {} }
    function run(args, done) {
        const job = jobs.createObject(dash, {command:["python3",script].concat(args), callback:done || null})
        job.running = true
    }
    function update() {
        run(["status"], result => { if (result) info = result })
        run(["dnd"], result => { if (result) dnd = result.paused })
    }
    function view(key) {
        const token = ++version
        feedback = ""
        rows = []
        page = key
        if (key === "" || key === "settings") fromSettings = false
        if (key === "settings") {
            working = false
            rows = settingsEntries
            return
        }
        if (key === "" || key === "outputs") { working = false; return }
        working = true
        run([key], data => {
            if (token !== version || page !== key) return
            working = false
            if (data) rows = data
            else feedback = "Data tidak tersedia"
        })
    }
    function back() {
        if (page === "settings") hide()
        else view(fromSettings ? "settings" : "")
    }
    function select(entry) {
        if (working) return
        if (page === "settings") {
            if (entry.target === "dnd") {
                working = true
                run(["dnd", "toggle"], result => {
                    working = false
                    if (result) dnd = result.paused
                })
            } else {
                fromSettings = true
                view(entry.target)
            }
        } else if (page === "outputs") {
            Pipewire.preferredDefaultAudioSink = entry
            back()
        } else if (page === "themes") {
            Quickshell.execDetached(["python3", Quickshell.shellPath("scripts/themes.py"), "apply", entry.id])
            dash.hide()
        } else if (page === "gallery") {
            working = true
            run(["wall",entry.value], data => {
                working = false
                if (data) { info = data; back() }
            })
        } else if (page === "display") {
            const returnToSettings = fromSettings
            hide()
            run(["apply",entry.action,entry.value], () => {
                update()
                setExpanded(true)
                if (returnToSettings) view("settings")
            })
        } else if (page === "history") {
            run(["restore",entry.id], data => { if (data && page === "history") rows = data })
        } else if (page === "clips") {
            run(["copy",entry.id], () => hide())
        }
    }
    function changeOption(entry, direction) {
        if (working) return
        const next = entry.kind === "bool" ? !entry.value :
                     entry.kind === "float" ? (entry.value + direction * 0.05).toFixed(2) : entry.value + direction
        working = true
        run(["tweak",entry.name,String(next)], data => {
            working = false
            if (data && page === "tweaks") rows = data
        })
    }
    Component.onCompleted: {
        settingsState.setText(settingsOpen ? "open" : "closed")
        if (!info.output) update()
        scene.forceActiveFocus()
    }
    onVisibleChanged: {
        if (visible) { update(); scene.forceActiveFocus() }
        else { page = ""; rows = [] }
    }
    Timer {
        interval: 4000; running: dash.visible; repeat: true
        onTriggered: {
            if (++dash.refreshCount % 4 === 0) dash.update()
            if (dash.page === "clips" && watcher.running)
                dash.run(["clips"], data => { if (data && dash.page === "clips") dash.rows = data })
        }
    }
    Process {
        id: watcher
        command: ["python3", dash.script, "watch"]
        onExited: code => { if (code && code !== 15) dash.feedback = "Clipboard watcher berhenti" }
    }
    property int session: 1
    property bool rest: false
    property bool counting: false
    property double deadline: 0
    property int remaining: 1500
    readonly property int duration: !rest ? 1500 : session === 4 ? 900 : 300
    function focusClick() {
        if (counting) counting = false
        else { deadline = Date.now() + remaining * 1000; counting = true }
    }
    function resetFocus() { counting = false; remaining = duration }
    function digits(n) { return String(n).padStart(2, "0") }
    Timer {
        interval: 500; running: dash.counting; repeat: true
        onTriggered: {
            dash.remaining = Math.max(0,Math.ceil((dash.deadline - Date.now())/1000))
            if (dash.remaining > 0) return
            dash.counting = false
            if (dash.rest) dash.session = dash.session % 4 + 1
            dash.rest = !dash.rest
            dash.remaining = dash.duration
            dash.notify(dash.rest ? "Sesi fokus selesai. Waktunya istirahat." : "Istirahat selesai. Siap fokus lagi.")
        }
    }
    Process {
        id: recording
        onExited: code => {
            dash.notify(code === 0 ? "Rekaman disimpan di ~/Videos" : "Rekaman berhenti. Periksa ~/Videos.")
        }
    }
    function capture(n) {
        if (n === 2 && captureDelay.running && captureDelay.action === 2) { captureDelay.stop(); return }
        if (n === 2 && recording.running) { recording.signal(2); return }
        if (captureDelay.running) return
        if (n === 2) Quickshell.execDetached(["notify-send","-t","1800","Rekaman mulai dalam 3 detik","Windows+D → Stop recording"])
        captureDelay.action = n
        hide()
        captureDelay.start()
    }
    Timer {
        id: captureDelay
        property int action
        interval: action === 2 ? 3000 : 340
        onTriggered: {
            const output = dash.info.output || dash.screen.name
            if (action === 2) {
                dash.hide()
                recording.command = ["python3",dash.script,"record",output]
                recording.running = true
            } else dash.run(["capture",action === 0 ? "area" : "full",output])
        }
    }
    screen: Quickshell.screens.find(s => s.name === "eDP-1") || Quickshell.screens[0]
    anchors { top: true; left: true; bottom: true }
    margins { top: 70; left: 8; bottom: 8 }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayershell.Overlay
    WlrLayershell.namespace: "quickshell-dashboard"
    implicitWidth: 460
    readonly property int mixerRows: Theme.glass ? Math.max(1, Math.min(3, apps.length)) : 3
    readonly property int mixerOffset: (3 - mixerRows) * 45
    color: "transparent"
    component Hit: MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
    }
    component T: Text {
        textFormat: Text.PlainText
        font.family: Theme.glass ? "Noto Sans" : Theme.fontPrimary
        font.pixelSize: Theme.animeNight ? 14 : 13
        color: Theme.textMain
    }
    component Icon: T {
        font.family: Theme.iconFontFamily
        color: Theme.glass ? Theme.accent : Theme.cyan
        font.pixelSize: 17
    }
    component Box: CyberBox {
        contentMargin: 0
        cutSize: 10
        accentLen: 14
        borderColor: Theme.glass ? Theme.animeNight ? Theme.glassBorder : Theme.withAlpha(Theme.cyanGlow, 0.25) : "#14506a"
        bgColor: Theme.glass ? Theme.animeNight ? Theme.withAlpha(Theme.bgPanel, 0.94) : Theme.withAlpha(Theme.bgPanelHover, 0.36) : "#081521"
    }
    component Heading: Row {
        property string glyph
        property string title
        x: 16; y: 13; spacing: 10
        Icon { text: parent.glyph; font.pixelSize: 16; anchors.verticalCenter: parent.verticalCenter }
        T {
            text: Theme.glass ? parent.title.charAt(0) + parent.title.slice(1).toLowerCase() : parent.title
            color: Theme.glass ? Theme.textMain : Theme.cyan
            font.letterSpacing: Theme.glass ? 0 : 1.5
            font.pixelSize: Theme.glass ? 14 : 12
            font.bold: true
        }
    }
    component Rule: Rectangle {
        x: 16; y: 44; width: parent.width-32; height: 1
        color: Theme.glass ? Theme.withAlpha(Theme.textMain, 0.16) : Theme.borderDark
    }
    component Chip: Box {
        id: chip
        property string label
        property real labelSize: 12
        signal clicked()
        signal resetRequested()
        Hit {
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: e => e.button === Qt.LeftButton ? chip.clicked() : chip.resetRequested()
        }
        property bool active: false
        height: 30; cutSize: Theme.glass ? 12 : 6; accentLen: 5
        borderColor: Theme.glass && active ? Theme.withAlpha(Theme.accent, 0.7) : Theme.glass ? Theme.glassBorder : "#14506a"
        accentColor: active ? Theme.cyan : "#24647c"
        bgColor: Theme.animeNight ? (active ? Theme.withAlpha(Theme.accent, 0.24) : Theme.bgCard)
                             : Theme.glass ? Theme.withAlpha(active ? Theme.accent : Theme.bgBase, 0.32)
                             : active ? "#103447" : "#07101b"
        T { anchors.centerIn: parent; text: chip.label; font.pixelSize: chip.labelSize; color: chip.active ? (Theme.animeNight ? Theme.textMain : Theme.cyanGlow) : Theme.textSecondary }
    }
    Item {
        id: scene
        x: -(dash.width + 8) * (1 - dash.revealProgress)
        opacity: dash.revealProgress
        enabled: dash.expanded
        // Skala hanya mengecil di layar pendek. Ruang ekstra ada di atas footer.
        readonly property int contentHeight: Theme.glass && dash.page === "settings" ? 668 : 906 - dash.mixerOffset
        readonly property real factor: Math.max(0.1, Math.min(1, dash.height / contentHeight, dash.width / 500))
        width: 500; height: dash.height / factor
        scale: factor; transformOrigin: Item.TopLeft
        CyberBox {
            visible: !Theme.glass || dash.page === ""
            anchors.fill: parent; anchors.margins: 2
            cutSize: 18; accentLen: 44; contentMargin: 0
            bgColor: Theme.glass ? Theme.withAlpha(Theme.bgBase, Theme.panelOpacity) : "#a6040b12"
            Item {
                x: 18; y: 18
                width: 460
                height: 36
                Icon {
                    id: arch
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: -2 / scene.factor
                    text: Theme.glass ? "\uf009" : "\uf303"
                    font.pixelSize: Theme.glass ? 22 : 28
                }
                T {
                    anchors.left: arch.right
                    anchors.leftMargin: 10
                    anchors.verticalCenter: parent.verticalCenter
                    text: Theme.glass ? "Dashboard" : "DASHBOARD"
                    font.pixelSize: Theme.glass ? 19 : 14
                    font.letterSpacing: Theme.glass ? 0 : 2
                    font.bold: true
                    color: Theme.glass ? Theme.textMain : Theme.cyan
                }
                Chip {
                    id: closeKey
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    width: 34
                    height: 34
                    labelSize: 18
                    label: "×"
                    onClicked: dash.hide()
                }
            }
            Rectangle {
                x: 18; y: 66; width: 460; height: 1
                color: Theme.glass ? Theme.glassBorder : Theme.borderDark
            }
            Box {
                x: 18; y: 82; width: 224; height: 192
                Heading { title: "FOCUS"; glyph: "\uf2f2" }
                T { anchors.right: parent.right; anchors.rightMargin: 16; y: 16; text: dash.digits(dash.session) + " / 04"; color: Theme.textMuted; font.pixelSize: Theme.animeNight ? 12 : 11 }
                Canvas {
                    x: 52; y: 40; width: 120; height: 101
                    property real fraction: dash.remaining / dash.duration
                    property color progressColor: Theme.glass ? (dash.rest ? Theme.success : Theme.accent) : Theme.cyan
                    onFractionChanged: requestPaint()
                    onProgressColorChanged: requestPaint()
                    onPaint: {
                        const c=getContext("2d")
                        c.reset()
                        c.translate(60,60)
                        if (Theme.glass) {
                            const start = Math.PI * 0.78
                            const length = Math.PI * 1.44
                            c.lineCap = "round"
                            c.lineWidth = 5
                            c.strokeStyle = Theme.glassBorder
                            c.beginPath()
                            c.arc(0, 0, 52, start, start + length)
                            c.stroke()
                            c.strokeStyle = progressColor
                            c.beginPath()
                            c.arc(0, 0, 52, start, start + length * fraction)
                            c.stroke()
                            return
                        }
                        for(let i=0;i<=48;i++){
                            let a=Math.PI*(0.78+i*1.44/48)
                            c.strokeStyle = i<Math.ceil(49*fraction) ? progressColor : "#19455d"
                            c.lineWidth=2
                            c.beginPath(); c.moveTo(49*Math.cos(a),49*Math.sin(a)); c.lineTo(56*Math.cos(a),56*Math.sin(a)); c.stroke()
                        }
                    }
                }
                T {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Theme.glass ? 80 : 85
                    text: dash.digits(Math.floor(dash.remaining/60))+":"+dash.digits(dash.remaining%60)
                    font.family: Theme.animeNight ? Theme.fontPrimary : Theme.glass ? "Noto Sans" : "DSEG7 Classic"
                    font.pixelSize: Theme.glass ? 24 : 21
                    font.weight: Theme.glass ? Font.DemiBold : Font.Normal
                }
                T { anchors.horizontalCenter: parent.horizontalCenter; y: 115; text: dash.rest ? "BREAK" : "POMODORO"; color: Theme.textMuted; font.pixelSize: Theme.animeNight ? 11 : 10 }
                Chip { x: 16; y: 147; width: 192; label: dash.counting ? "PAUSE" : dash.remaining !== dash.duration ? "RESUME" : dash.rest ? "START BREAK" : "START FOCUS"; active: true
                    onClicked: dash.focusClick()
                    onResetRequested: dash.resetFocus() }
            }
            Box {
                x: 254; y: 82; width: 224; height: 192
                Heading { title:"CAPTURE"; glyph:"\uf030" }
                Rule {}
                Repeater {
                    model: [["\uf125","Select area","01"],["\uf108","Full screen","02"],["\uf111","Record screen","03"]]
                    delegate: Item {
                        x: 16; y: 54 + index*44; width:192; height:34
                        Rectangle {
                            visible: Theme.glass && captureHit.containsMouse
                            anchors.fill: parent; anchors.margins: -5
                            radius: 12; color: Theme.withAlpha(Theme.accent, 0.16)
                        }
                        Icon { text: modelData[0]; font.pixelSize: 15; anchors.verticalCenter: parent.verticalCenter; color: index===2 ? Theme.danger : Theme.glass ? Theme.accent : Theme.cyan }
                        T { x: 30; anchors.verticalCenter: parent.verticalCenter; text: index !== 2 ? modelData[1] : recording.running ? "Stop recording" : captureDelay.running && captureDelay.action === 2 ? "Cancel" : modelData[1] }
                        Hit { id: captureHit; hoverEnabled: true; onClicked: dash.capture(index) }
                        T { visible: !Theme.glass; anchors.right: parent.right; y: 8; text: modelData[2]; font.pixelSize:11; color:Theme.textMuted }
                    }
                }
            }
            Box {
                x: 18; y: 286; width: 460; height: 198 - dash.mixerOffset
                Heading { title:"APP MIXER"; glyph:"\uf1de" }
                T {
                    anchors.right: parent.right; anchors.rightMargin: 16; y: 15; width: 252
                    horizontalAlignment: Text.AlignRight; elide: Text.ElideMiddle
                    text: (dash.sink ? dash.sink.description || dash.sink.name : "Audio output") + "  ⌄"
                    color:Theme.textSecondary; font.pixelSize:12
                    Hit { anchors.margins: -6; onClicked: dash.view("outputs") }
                }
                Rule {}
                ListView {
                    x: 17; y: 52; width: 426; height: 136 - dash.mixerOffset
                    clip: true; model: dash.apps
                    boundsBehavior: Flickable.StopAtBounds
                    T { anchors.centerIn: parent; visible: !dash.streams.length; text: "Belum ada aplikasi yang memutar audio"; color: Theme.textMuted }
                    delegate: Item {
                        id: channel
                        required property var modelData
                        readonly property string app: modelData.name
                        readonly property var tracks: modelData.nodes.filter(n => n && n.audio).map(n => n.audio)
                        readonly property bool muted: tracks.every(track => track.muted)
                        readonly property real level: Math.max(0, ...tracks.map(track => track.volume))
                        function setLevel(v) {
                            for (const track of tracks) track.volume = Math.max(0, Math.min(1, v))
                        }
                        function toggleMute() {
                            const next = !muted
                            for (const track of tracks) track.muted = next
                        }
                        width: 426; height: 45
                        Icon {
                            y: 10
                            text: /firefox/i.test(channel.app) ? "\uf269" : /spotify/i.test(channel.app) ? "\uf1bc" : /discord/i.test(channel.app) ? "\uf1ff" : "\uf001"
                        }
                        T { x: 30; y: 13; width: 83; elide: Text.ElideRight; text: channel.app }
                        Rectangle {
                            x: 119; y: 20; width: 216; height: 4
                            radius: Theme.glass ? height / 2 : 0
                            color: Theme.glass ? Theme.glassBorder : "#193548"
                            Rectangle {
                                width: parent.width*Math.min(1, channel.level); height: 4
                                radius: parent.radius
                                color: channel.muted ? Theme.textMuted : Theme.glass ? Theme.accent : Theme.cyan
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: parent.width - width / 2
                                    width: Theme.glass ? 12 : 5
                                    height: Theme.glass ? 12 : 14
                                    radius: Theme.glass ? width / 2 : 0
                                    color: Theme.glass ? Theme.textMain : "#c0f8ff"
                                }
                            }
                            Hit {
                                anchors.topMargin: -14; anchors.bottomMargin: -14
                                onPressed: e => channel.setLevel(e.x/width)
                                onPositionChanged: e => { if (pressed) channel.setLevel(e.x/width) }
                                onWheel: e => { channel.setLevel(channel.level + Math.sign(e.angleDelta.y)*0.05) }
                            }
                        }
                        T { x: 345; y: 13; width: 44; horizontalAlignment: Text.AlignRight; text: Math.round(channel.level*100)+"%" }
                        Icon {
                            x: 405; y: 13; text:channel.muted ? "\uf026" : "\uf028"
                            color: channel.muted ? Theme.danger : Theme.textSecondary; font.pixelSize:15
                            Hit { anchors.margins: -7; onClicked: channel.toggleMute() }
                        }
                    }
                }
            }
            Box {
                x: 18; y: 496 - dash.mixerOffset; width: 460; height: 194
                Heading { title:"DESKTOP"; glyph:"\uf108" }
                T { anchors.right: parent.right; anchors.rightMargin: 16; y: 16; text:dash.info.output || dash.screen.name; color:Theme.textMuted; font.pixelSize:12 }
                Rule {}
                Item {
                    id: wallpaper
                    x: 16; y: 60; width: 190; height: 116
                    layer.enabled: Theme.glass && GraphicsInfo.api !== GraphicsInfo.Software
                    layer.effect: MultiEffect { maskEnabled: true; maskSource: wallpaperMask }
                    Rectangle {
                        id: wallpaperMask
                        anchors.fill: parent
                        visible: false
                        layer.enabled: wallpaper.layer.enabled
                        radius: 13
                    }
                    Image {
                        anchors.fill: parent
                        source: dash.info.wallpaper || ""
                        asynchronous: true
                        sourceSize.width: 380
                        fillMode: Image.PreserveAspectCrop
                        clip: true
                    }
                    Rectangle {
                        anchors.bottom: parent.bottom; width: parent.width; height: 28
                        color: Theme.glass ? Theme.withAlpha(Theme.bgBase, 0.78) : "#d9040b12"
                        T { x: 10; anchors.verticalCenter: parent.verticalCenter; text: "Wallpaper"; font.pixelSize: 12 }
                        Icon { x: 167; anchors.verticalCenter: parent.verticalCenter; text: "\uf105"; font.pixelSize: 14 }
                    }
                    Hit { onClicked: dash.view("gallery") }
                }
                T { x: 224; y: 61; text:dash.info.width ? dash.info.width+" × "+dash.info.height : "—"; font.pixelSize:16; font.bold: true }
                T { x: 224; y: 87; text: dash.info.hz ? dash.info.hz+" Hz  /  Scale "+Math.round(dash.info.scale*100)+"%" : ""; color:Theme.textSecondary; font.pixelSize:12 }
                Chip { x: 224; y: 113; width: 219; label: "Display settings"; onClicked: dash.view("display") }
                Chip { x: 224; y: 148; width: 219; label: "Hyprland tweaks"; onClicked: dash.view("tweaks") }
            }
            Repeater {
                model:[["\uf0f3","NOTIFICATIONS","Do not disturb"],["\uf0ea","CLIPBOARD","Recent items"]]
                delegate: Box {
                    x: 18+236*index; y: 702 - dash.mixerOffset; width:224; height:106
                    Heading { glyph:modelData[0]; title:modelData[1] }
                    Rule {}
                    T { x:16; y:65; text:modelData[2]; font.pixelSize:12 }
                    Hit { onClicked: dash.view(index ? "clips" : "history") }
                    Chip {
                        x:159; y:58; width:49
                        label: index ? "›" : dash.dnd ? "ON" : "OFF"
                        active: index ? watcher.running : dash.dnd
                        onClicked: {
                            if (index) dash.view("clips")
                            else dash.run(["dnd","toggle"], result => { if(result) dash.dnd=result.paused })
                        }
                    }
                }
            }
            Rectangle { x:18; y: scene.height - 76; width:460; height:1; color:Theme.glass ? Theme.glassBorder : Theme.borderDark }
            Item {
                x:18; y: scene.height - 67; width:Theme.glass ? 460 : 150; height:42
                Icon { x: 2; anchors.verticalCenter: parent.verticalCenter; text: "\uf013"; font.pixelSize: 15 }
                T { x: 30; anchors.verticalCenter: parent.verticalCenter; text: "Tema"; color: Theme.textSecondary }
                T {
                    visible: Theme.glass
                    anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                    text: Theme.name + "  ›"; color: Theme.textMain
                }
                Hit { onClicked: dash.view("themes") }
            }
            Row { visible: !Theme.glass; x:446; y: scene.height - 51; spacing:4; Repeater { model:3; Rectangle { width:5; height:13; rotation:22; color:index===0?Theme.cyan:Theme.borderDark } } }
        }
        Box {
            id: detail
            visible: dash.page !== ""
            anchors.fill: parent
            anchors.margins: 2
            contentMargin: 18
            bgColor: Theme.glass ? Theme.withAlpha(Theme.bgBase, Theme.panelOpacity) : Theme.bgPanel
            cutSize: 18
            accentLen: 40
            borderColor: Theme.glass ? Theme.glassBorder : Theme.cyan
            MouseArea { anchors.fill: parent }
            T {
                x: 4; y: 12; color: Theme.glass ? Theme.textMain : Theme.cyanGlow
                font.pixelSize: 18; font.letterSpacing: Theme.glass ? 0 : 2
                font.bold: Theme.glass
                readonly property string title: ({"settings":"SETTINGS","gallery":"WALLPAPER","clips":"CLIPBOARD","history":"NOTIFICATIONS",
                    "outputs":"AUDIO OUTPUT","tweaks":"HYPRLAND TWEAKS","display":"DISPLAY","themes":"PILIH TEMA"})[dash.page] || ""
                text: Theme.glass ? title.charAt(0) + title.slice(1).toLowerCase() : title
            }
            Chip { anchors.right: parent.right; y: 8; width: 92; label: "‹ Kembali"; active:true; onClicked: dash.back() }
            Rule { y: 56; x: 0; width: parent.width }
            T {
                id: hint
                y: dash.page === "settings" ? 57 : 72; width: parent.width; wrapMode: Text.Wrap; color: Theme.textSecondary
                text: ({"gallery":"Pilih wallpaper untuk desktop dan lockscreen.",
                    "clips":"Riwayat teks lokal untuk sesi ini, maksimal 50 entri. Teks sensitif bisa ikut tersimpan. Klik entri untuk menyalin.",
                    "history":"Klik notifikasi untuk menampilkannya lagi.",
                    "outputs":"Pilih output audio utama.",
                    "themes":"Pilih tema untuk desktop. Aplikasi yang punya tema sendiri mungkin perlu dibuka ulang.",
                    "tweaks":"Berlaku sampai konfigurasi Hyprland dimuat ulang.",
                    "display":"Perubahan sementara. Konfirmasi dalam 12 detik atau layar kembali ke mode awal."})[dash.page] || ""
            }
            Chip {
                id: historyToggle
                visible: dash.page === "clips"
                y: hint.y + hint.height + 18; width: parent.width
                label: watcher.running ? "HENTIKAN RIWAYAT" : "AKTIFKAN RIWAYAT TEKS"
                active: watcher.running
                onClicked: { watcher.running = !watcher.running; dash.view("clips") }
            }
            ListView {
                id: detailList
                anchors.left: parent.left; anchors.right: parent.right
                y: (historyToggle.visible ? historyToggle.y + historyToggle.height : hint.y + hint.height) + 18
                height: parent.height - y
                clip: true; spacing: 10
                model: dash.page === "outputs" ? dash.outputs : dash.rows
                boundsBehavior: Flickable.StopAtBounds
                onModelChanged: positionViewAtBeginning()
                T {
                    anchors.centerIn: parent; visible: !detailList.count
                    text: dash.working ? "Memuat…" : dash.feedback || "Belum ada data"
                    color: Theme.textMuted
                }
                delegate: Box {
                    id: option
                    required property var modelData
                    readonly property var item: modelData
                    readonly property bool tweak: dash.page === "tweaks"
                    readonly property bool settingsItem: dash.page === "settings"
                    width: detailList.width - 4; height: settingsItem ? 80 : dash.page === "gallery" ? 100 : 64
                    accentColor: item === dash.sink ? Theme.success : Theme.cyan
                    Image {
                        visible: dash.page === "gallery"
                        x: 10; y: 8; width: 134; height: 84
                        fillMode: Image.PreserveAspectCrop; clip: true; asynchronous: true
                        sourceSize.width: 268
                        source: visible ? option.item.url || "" : ""
                    }
                    T {
                        visible: !option.settingsItem
                        x: dash.page === "gallery" ? 158 : 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: option.width - x - (option.tweak ? 168 : 22)
                        elide: Text.ElideRight; maximumLineCount: 2; wrapMode: Text.Wrap
                        text: dash.page === "outputs" ? option.item.description || option.item.name :
                            (option.item.detail ? option.item.detail + "  /  " : "") + (option.item.name || "—")
                    }
                    Row {
                        visible: option.settingsItem
                        x: 20; anchors.verticalCenter: parent.verticalCenter; spacing: 16
                        Icon { width: 26; horizontalAlignment: Text.AlignHCenter; text: option.item.icon || ""; font.pixelSize: 21; anchors.verticalCenter: parent.verticalCenter }
                        Column {
                            spacing: 5
                            T { text: option.item.name || ""; font.pixelSize: 15; font.bold: true }
                            T { text: option.item.detail || ""; color: Theme.textSecondary; font.pixelSize: 12 }
                        }
                    }
                    T {
                        visible: option.settingsItem
                        anchors.right: parent.right; anchors.rightMargin: 18
                        anchors.verticalCenter: parent.verticalCenter
                        text: option.item.target === "dnd" ? (dash.dnd ? "ON" : "OFF") : "›"
                        color: option.item.target === "dnd" && !dash.dnd ? Theme.textSecondary : Theme.cyan
                        font.pixelSize: option.item.target === "dnd" ? 13 : 22
                    }
                    Hit { enabled: !option.tweak; onClicked: dash.select(option.item) }
                    Row {
                        visible: option.tweak; anchors.verticalCenter: parent.verticalCenter
                        anchors.right: parent.right; anchors.rightMargin: 14; spacing: 8
                        Chip { visible: option.tweak && option.item.kind !== "bool"; width: 36; label: "−"; onClicked: dash.changeOption(option.item,-1) }
                        T {
                            visible: option.tweak && option.item.kind !== "bool"
                            width: 54; horizontalAlignment: Text.AlignHCenter; y: 7
                            text: visible ? (option.item.kind === "float" ? Math.round(option.item.value * 100)+"%" : option.item.value) : ""
                        }
                        Chip {
                            readonly property bool isFlag: option.tweak && option.item.kind === "bool"
                            width: isFlag ? 78 : 36; label: isFlag ? (option.item.value ? "ON" : "OFF") : "+"
                            active: isFlag && !!option.item.value
                            onClicked: dash.changeOption(option.item,1)
                        }
                    }
                }
            }
        }
        focus: true
        Keys.onEscapePressed: dash.page ? dash.back() : dash.hide()
    }
}
