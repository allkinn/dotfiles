import "core"
import "modules/Shared"
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

PanelWindow {
    id: panel

    // Keep the surface mapped until its closing animation finishes.
    property bool expanded: false
    visible: false
    property real revealProgress: 0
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
        target: panel
        property: "revealProgress"
        easing.type: Easing.OutCubic
        onFinished: {
            if (!panel.expanded) {
                panel.visible = false;

            }
        }
    }
    anchors { top: true; right: true; bottom: true }
    margins { top: 70; bottom: 8; right: 8 }
    implicitWidth: 460
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    WlrLayershell.layer: WlrLayershell.Overlay
    WlrLayershell.namespace: "resolusi27"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    property var s: ({})
    ListModel { id: dailyTasks }
    property var journalList: []
    property var targetsList: []
    property var yearList: []
    property int tab: 0
    property string detailKey: ""
    property string actionKey: ""
    property bool agendaOpen: false
    property bool morningOpen: false
    property bool prayerOpen: false
    property bool modeOpen: false
    property color muted: Theme.textSecondary
    property string failure: ""
    function send(op, key="", value="") {
        if (s.day && engine.running)
            engine.write(JSON.stringify({op:op,key:key,value:value,day:s.day})+"\n")
    }
    function openToday() {
        modeOpen=false
        tab=0
        send("nav","",0)
        setExpanded(true)
        scroll.contentY=0
    }
    onTabChanged: {
        modeOpen=false
        scroll.contentY=0
        detailKey=""
        actionKey=""
    }
    onSChanged: { if (tab===4 && !s.today && !s.future) tab=0 }
    IpcHandler {
        target: "tracker"
        function toggle(): void { if(panel.expanded) panel.setExpanded(false); else panel.openToday() }
        function open(): void { panel.openToday() }
        function close(): void { panel.setExpanded(false) }
    }
    Process {
        id: engine
        command: ["/usr/bin/python3","-B","-u","/home/allkinn/.config/quickshell/tracker/tracker.py"]
        stdinEnabled: true
        running: true
        stdout: SplitParser {
            onRead: data => {
                const next=JSON.parse(data)
                if (!panel.journalList.length) panel.journalList=next.journal
                if (!panel.targetsList.length) panel.targetsList=next.targets
                if (JSON.stringify(panel.yearList)!==JSON.stringify(next.year)) panel.yearList=next.year
                if (panel.s.day!==next.day || JSON.stringify(panel.s.items) !== JSON.stringify(next.items)) {
                    panel.detailKey=""
                    panel.actionKey=""
                    if (panel.s.day!==next.day) { panel.agendaOpen=false; panel.modeOpen=false }
                    dailyTasks.clear()
                    for (const item of next.items) dailyTasks.append({entry:item})
                }
                panel.s=next
            }
        }
        onExited: panel.failure="Tracker berhenti. Muat ulang Quickshell."
    }
    component Txt: Text {
        color: Theme.textMain
        font.family: Theme.glass ? "Noto Sans" : Theme.fontPrimary
        font.pixelSize: Theme.animeNight ? 14 : 13
        textFormat: Text.PlainText
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }
    component Btn: Button {
        id: b
        property bool accent: false
        implicitHeight: 36
        implicitWidth: Math.max(34, caption.implicitWidth+20)
        opacity: enabled ? 1 : 0.4
        contentItem: Text {
            id: caption
            text: b.text
            font.family: Theme.glass ? "Noto Sans" : Theme.fontPrimary
            font.pixelSize: 12
            font.bold: b.accent
            color: b.accent ? (Theme.animeNight ? Theme.textMain : Theme.cyanGlow) : Theme.textSecondary
            verticalAlignment: Text.AlignVCenter
            horizontalAlignment: Text.AlignHCenter
        }
        background: CyberBox {
            contentMargin: 0
            cutSize: 6
            accentLen: 5
            accentColor: b.accent || b.hovered ? Theme.cyan : "#24647c"
            bgColor: Theme.animeNight ? (b.down || b.accent ? Theme.withAlpha(Theme.accent, 0.24) : Theme.bgCard)
                                 : Theme.glass ? Theme.withAlpha(b.down || b.accent ? Theme.accent : Theme.bgPanelHover, b.accent ? 0.33 : 0.18)
                                 : b.down || b.accent ? "#103447" : b.hovered ? Theme.bgPanelHover : "#07101b"
            borderColor: Theme.glass && b.accent ? Theme.accent : b.activeFocus ? Theme.cyan : Theme.glass ? Theme.glassBorder : "#14506a"
        }
    }
    component Note: TextField {
        id: note
        required property string field
        property string stamp: panel.s.day ?? ""
        function sync() { text=panel.s.values?.[field] ?? "" }
        Component.onCompleted: sync()
        onStampChanged: Qt.callLater(sync)
        property string savedText: panel.s.values?.[field] ?? ""
        onSavedTextChanged: if (!activeFocus && text!==savedText) sync()
        onTextEdited: if (stamp) panel.send("note",field,text)
        Layout.fillWidth: true
        implicitHeight: 39
        color: Theme.textMain
        placeholderTextColor: panel.muted
        leftPadding: 10
        font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
        font.pixelSize: 12
        background: CyberBox {
            contentMargin: 0; cutSize: 5; accentLen: 4
            bgColor: Theme.glass ? Theme.withAlpha(Theme.bgBase, 0.45) : "#07101b"
            borderColor: note.activeFocus ? Theme.cyan : Theme.borderDark
            accentColor: note.activeFocus ? Theme.cyan : "#24647c"
        }
    }
    component Task: CheckBox {
        id: task
        required property string field
        Layout.fillWidth: true
        checked: panel.s.values?.[field]==="1"
        nextCheckState: function() { return checkState }
        onClicked: panel.send(panel.s.morning?.includes(field) ? "morning" : "toggle",field)
        indicator: Rectangle {
            width: 19; height: 19; radius: Theme.glass ? 9.5 : 2; y: (parent.height-height)/2
            color: task.checked ? Theme.success : "transparent"
            border.color: task.checked ? Theme.success : panel.muted
            Text { anchors.centerIn: parent; text: task.checked ? "✓" : ""; color: Theme.bgBase }
        }
        contentItem: Txt {
            text: task.text
            leftPadding: 29
            color: task.checked ? Theme.success : Theme.textMain
        }
    }
    CyberBox {
        opacity: panel.revealProgress
        enabled: panel.expanded
        transform: Translate { x: (panel.width + 8) * (1 - panel.revealProgress) }
        anchors.fill: parent
        anchors.margins: 2
        cutSize: 18; accentLen: 44; contentMargin: 0
        bgColor: Theme.glass ? Theme.withAlpha(Theme.bgBase, Theme.animeNight ? Theme.panelOpacity : 0.46) : "#a6040b12"
        focus: true
        Keys.onEscapePressed: panel.setExpanded(false)
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 17
            spacing: 12
            RowLayout {
                Text { text: Theme.glass ? "\uf073" : "\uf303"; font.family: Theme.iconFontFamily; font.pixelSize: Theme.glass ? 21 : 28; color: Theme.glass ? Theme.accent : Theme.cyan }
                Txt { text: Theme.glass ? "Tracking" : "TRACKING"; font.bold: true; font.letterSpacing: Theme.glass ? 0 : 2; font.pixelSize: Theme.glass ? 18 : 13; color: Theme.glass ? Theme.textMain : Theme.cyan }
                Btn { text: "×"; onClicked: panel.setExpanded(false) }
            }
            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: 1
                Layout.topMargin: -6
                Layout.bottomMargin: 0
                color: Theme.glass ? Theme.glassBorder : Theme.borderDark
            }
            RowLayout {
                Btn { text: "‹"; onClicked: panel.send("nav","",-1) }
                Txt { text: panel.s.stamp ?? "Memuat…"; horizontalAlignment: Text.AlignHCenter }
                Btn { text: "›"; onClicked: panel.send("nav","",1) }
                Btn { text: "Kini"; visible: !panel.s.today; onClicked: panel.openToday() }
            }
            RowLayout {
                Repeater {
                    model: ["Harian","Jurnal","Skill","2027"]
                    Btn {
                        required property int index
                        required property string modelData
                        Layout.fillWidth: true
                        text: modelData
                        accent: panel.tab===index
                        onClicked: panel.tab=index
                    }
                }
            }
            Txt { text: panel.failure; visible: text.length>0; color: Theme.danger }
            Flickable {
                id: scroll
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                contentHeight: body.implicitHeight
                ScrollBar.vertical: ScrollBar {}
                ColumnLayout {
                    id: body
                    width: scroll.width-7
                    spacing: 12
                    ColumnLayout {
                        visible: panel.tab===0
                        Layout.fillWidth: true
                        spacing: 14
                        ColumnLayout {
                            visible: !!panel.s.today || !!panel.s.future
                            spacing: 5
                            RowLayout {
                                Txt { text:"Mode hari"; color:panel.muted; font.pixelSize:12 }
                                Btn {
                                    text: (panel.s.mode ?? "Normal") + (panel.modeOpen ? "  ▴" : "  ▾")
                                    Layout.preferredWidth: 145
                                    onClicked: panel.modeOpen=!panel.modeOpen
                                }
                            }
                            ColumnLayout {
                                visible: panel.modeOpen
                                spacing: 2
                                Repeater {
                                    model: [["Normal","Jadwal rutin"],["Minimum","TA 15 menit"],["Deadline","TA dan evaluasi"],["Libur","Istirahat"]]
                                    delegate: Button {
                                        id: modeChoice
                                        required property var modelData
                                        Layout.fillWidth: true
                                        implicitHeight: 38
                                        property bool selected: panel.s.mode===modelData[0]
                                        contentItem: RowLayout {
                                            Txt { text: (modeChoice.selected ? "✓  " : "   ") + modeChoice.modelData[0]; color:modeChoice.selected ? Theme.cyan : Theme.textMain }
                                            Text { text:modeChoice.modelData[1]; font.family:Theme.fontPrimary; font.pixelSize:11; color:panel.muted }
                                        }
                                        background: Rectangle {
                                            radius: Theme.buttonRadius
                                            color: Theme.glass ? Theme.withAlpha(modeChoice.hovered ? Theme.accent : Theme.bgPanel, 0.4) : modeChoice.hovered ? "#103447" : "#081521"
                                            border.color: Theme.glass ? Theme.glassBorder : Theme.borderDark
                                        }
                                        onClicked: {
                                            panel.modeOpen=false
                                            if (!selected) panel.send("mode","",modelData[0])
                                        }
                                    }
                                }
                            }
                            Rectangle { Layout.fillWidth:true; implicitHeight:1; color:Theme.borderDark }
                        }
                        Txt { visible: !panel.s.today && !panel.s.future; text: "Riwayat  ·  "+(panel.s.mode ?? "") }
                        RowLayout {
                            Txt { text: "AGENDA"; color: Theme.cyan; font.bold: true }
                            Btn { text: panel.agendaOpen ? "Tutup" : "Lihat"; onClicked: panel.agendaOpen=!panel.agendaOpen }
                        }
                        Repeater {
                            model: panel.s.upcomingAgenda ?? []
                            Txt {
                                required property var modelData
                                required property int index
                                visible: index===0 || panel.agendaOpen
                                text: modelData.day.split("-").reverse().join("/") + "  ·  " + modelData.text
                                maximumLineCount: panel.agendaOpen ? 20 : 2
                                elide: Text.ElideRight
                            }
                        }
                        Note { field: "agenda"; placeholderText: "Agenda tanggal ini · jam bila sudah pasti"; visible: panel.agendaOpen && (!!panel.s.today || !!panel.s.future) }
                        RowLayout {
                            visible: !!panel.s.recovery
                            Txt { text: "Mulai lagi dengan satu langkah kecil?" }
                            Btn { text: "15 menit"; onClicked: panel.send("mode","","Minimum") }
                        }
                        Note { visible: !!panel.s.recovery; field: "reason"; placeholderText: "Kendala kemarin, kalau mau dicatat" }
                        Txt { visible: panel.s.mode==="Libur"; text: "Hari libur · Waktunya istirahat." }
                        RowLayout {
                            visible: panel.s.mode==="Normal" || panel.s.mode==="Deadline"
                            Txt { text: "Setelah Subuh"; color: Theme.cyan; font.bold: true }
                            Btn { text: panel.morningOpen ? "Tutup" : "Rutinitas"; onClicked: panel.morningOpen=!panel.morningOpen }
                        }
                        ColumnLayout {
                            visible: panel.morningOpen && (panel.s.mode==="Normal" || panel.s.mode==="Deadline")
                            Repeater {
                                model: panel.s.morning ?? []
                                Task {
                                    required property string modelData
                                    field: modelData
                                    text: modelData
                                    enabled: !!panel.s.today
                                }
                            }
                        }
                        Txt { visible: !!panel.s.prayerBreak; text: "Jeda salat " + (panel.s.prayerBreak ?? ""); color:Theme.cyan }
                        Repeater {
                            model: dailyTasks
                            CyberBox {
                                id: card
                                required property var entry
                                property var task: entry
                                property bool active: task.key===panel.s.key
                                property bool detailed: panel.detailKey===task.key
                                property bool opened: active || detailed
                                property bool finished: ["done","skipped","missed"].includes(task.status)
                                Layout.fillWidth: true
                                implicitHeight: taskBody.implicitHeight+(opened ? 28 : 18)
                                contentMargin: 0; cutSize: 10; accentLen: 14
                                bgColor: Theme.animeNight ? (active ? Theme.withAlpha(Theme.accent, 0.2) : Theme.bgPanel)
                                    : Theme.glass ? Theme.withAlpha(active ? Theme.accent : Theme.bgPanelHover, active ? 0.19 : 0.37) : "#081521"
                                borderColor: active ? Theme.accent : Theme.glass ? Theme.glassBorder : "#14506a"
                                MouseArea {
                                    anchors { left:parent.left; right:parent.right; top:parent.top }
                                    height: 43
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (card.active) panel.actionKey=panel.actionKey===card.task.key ? "" : card.task.key
                                        else panel.detailKey=card.detailed ? "" : card.task.key
                                    }
                                }
                                ColumnLayout {
                                    id: taskBody
                                    anchors { left: parent.left; right: parent.right; top: parent.top; margins: 14; topMargin: card.opened ? 14 : 9 }
                                    spacing: 9
                                    RowLayout {
                                        Layout.fillWidth: true
                                        implicitHeight: 26
                                        Txt {
                                            text: card.task.hour+"  ·  "+card.task.title
                                            color: Theme.animeNight && card.task.status === "done" ? Theme.success
                                                 : Theme.glass ? Theme.textMain : Theme.cyan
                                            font.bold: true
                                        }
                                        Text {
                                            color: Theme.animeNight && card.task.status === "done" ? Theme.success
                                                 : Theme.animeNight && card.active ? Theme.accent : panel.muted
                                            font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                                            font.pixelSize: 12
                                            text: ({planned:"Terjadwal",running:"Berjalan",paused:"Jeda",expired:"Waktu habis",done:"Selesai",skipped:"Dilewati",missed:"Terlewat",deferred:"Ditunda"})[card.task.status]
                                        }
                                    }
                                    Txt { visible: card.opened; text: card.task.desc; font.pixelSize: 14 }
                                    Txt {
                                        visible: card.opened && !!card.task.phase
                                        text: ({ "1":"Sesi 1 / 2 · 40 menit", "break":"Jeda · 5 menit", "2":"Sesi 2 / 2 · 40 menit" })[card.task.phase] ?? ""
                                        color:panel.muted; font.pixelSize:11
                                    }
                                    Txt { visible: card.opened && card.task.status==="deferred"; text: "Lanjut "+Qt.formatTime(new Date(Number(card.task.until)*1000),"hh:mm") }
                                    RowLayout {
                                        visible: card.active && panel.s.today
                                        Txt {
                                            property int secs: panel.s.seconds ?? 0
                                            text: String(Math.floor(secs/60)).padStart(2,"0")+":"+String(secs%60).padStart(2,"0")
                                            font.family: Theme.animeNight ? Theme.fontPrimary : Theme.glass ? "Noto Sans" : Theme.fontPrimary
                                            color: Theme.cyan; font.pixelSize: 32; font.bold: true
                                        }
                                        Btn { text: panel.s.action ?? ""; accent:true; onClicked: panel.send("timer",card.task.key) }
                                        Btn { text: "Selesai"; onClicked: panel.send("done",card.task.key) }
                                        Btn { text: "⋯"; onClicked: panel.actionKey=panel.actionKey===card.task.key ? "" : card.task.key }
                                    }
                                    Btn {
                                        visible: card.active && !!panel.s.today && (card.task.phase==="1" || card.task.phase==="break")
                                        text: card.task.phase==="1" ? "Ke jeda" : "Ke sesi kedua"
                                        onClicked: panel.send("advance","TA")
                                    }
                                    RowLayout {
                                        visible: !!panel.s.today && card.active && panel.actionKey===card.task.key
                                        Btn { text:"Tunda 15 mnt"; onClicked: panel.send("later",card.task.key,15) }
                                        Btn { text:"30 mnt"; onClicked: panel.send("later",card.task.key,30) }
                                        Btn { text:"60 mnt"; onClicked: panel.send("later",card.task.key,60) }
                                        Btn { text:"Lewati"; onClicked: panel.send("skip",card.task.key) }
                                    }
                                    Btn {
                                        visible: !!panel.s.today && !card.active && card.detailed
                                        text: card.finished ? "Buka kembali" : card.task.status==="deferred" ? "Lanjut sekarang" : "Jadikan fokus"
                                        onClicked: panel.send(card.finished ? "reset" : card.task.status==="deferred" ? "resume" : "order",card.task.key)
                                    }
                                    Note { visible: card.opened && card.task.key==="TA"; field:"result"; placeholderText:"Hasil TA pagi" }
                                    Note { visible: card.opened && card.task.key==="follow"; field:"followResult"; placeholderText:"Hasil TA lanjutan" }


                                    Note { visible: card.opened && card.task.key==="Lab"; field:"proof"; placeholderText:"Bukti praktik atau tautan repo" }
                                    Txt {
                                        visible: card.opened && card.task.key!=="Review"
                                        property bool recorded: !!panel.s.values?.[card.task.field]?.trim()
                                        text: recorded ? "Bukti dicatat" : "Belum ada bukti"
                                        color: recorded ? Theme.success : panel.muted; font.pixelSize: 11
                                    }
                                    Note { visible: card.opened && card.task.key==="Review"; field:"review"; placeholderText:"Hasil dan hambatan hari ini" }
                                    Btn { visible: card.opened && card.task.key==="Review"; text:"Langkah besok · Jurnal"; onClicked:panel.tab=1 }
                                }
                            }
                        }

                    }
                    ColumnLayout {
                        visible: panel.tab===4
                        Layout.fillWidth: true
                        spacing: 9
                        Txt { text: "JADWAL  ·  WITA"; color: Theme.cyan; font.bold:true }
                        Txt { text: "Fokus TA"; color: Theme.textSecondary }
                        TextArea {
                            id: focusEdit
                            Layout.fillWidth:true
                            Layout.minimumHeight: 58
                            padding: 12
                            wrapMode: TextEdit.Wrap
                            font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                            font.pixelSize: Theme.animeNight ? 14 : 13
                            text: panel.s.focus ?? ""
                            color: Theme.textMain
                            background: Rectangle {
                                radius: Theme.glass ? 12 : 3
                                color: Theme.glass ? Theme.withAlpha(Theme.bgBase, Theme.panelOpacity) : "#07101b"
                                border.color: focusEdit.activeFocus ? Theme.cyan : Theme.glass ? Theme.glassBorder : Theme.borderDark
                            }
                            function saveFocus() {
                                if (text.trim() && text.trim() !== panel.s.focus) panel.send("focus", "", text.trim())
                                else text = panel.s.focus ?? ""
                            }
                            Keys.onReturnPressed: focusEdit.focus = false
                            Keys.onEnterPressed: focusEdit.focus = false
                            onActiveFocusChanged: if (!activeFocus) saveFocus()
                        }
                        Txt { Layout.topMargin: 10; font.bold: true; color: Theme.cyan; text: "Pengingat harian" }
                        Repeater {
                            model: [["TA","TA"],["Lab","Skill"],["follow","TA lanjutan"],["Review","Evaluasi"]]
                            RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 10
                                Txt { text: parent.modelData[1] }
                                ScheduleField {
                                    slot: parent.modelData[0]
                                    saved: panel.s.hours?.[slot] ?? ""
                                    onTimeEdited: value => panel.send("hour", slot, value)
                                }
                                Btn {
                                    Layout.preferredWidth: 78
                                    accent: !!panel.s.enabled?.[parent.modelData[0]]
                                    text: accent ? "Aktif" : "Mati"
                                    onClicked: panel.send("reminder",parent.modelData[0])
                                }
                            }
                        }
                        RowLayout {
                            Layout.topMargin: 8
                            Txt { text:"Jeda salat Makassar"; color:Theme.cyan; font.bold: true }
                            Btn { text:panel.prayerOpen ? "Tutup" : "Atur jam"; onClicked:panel.prayerOpen=!panel.prayerOpen }
                        }
                        ColumnLayout {
                            visible:panel.prayerOpen
                            Txt { text:"Rata-rata 2026 · WITA. Pengingat dijeda 30 menit. Ubah jam untuk tanggal ini atau kosongkan untuk kembali ke rata-rata."; color:panel.muted }
                            Repeater {
                                model: ["Subuh","Zuhur","Asar","Maghrib","Isya"]
                                RowLayout {
                                    required property string modelData
                                    Txt { text:parent.modelData }
                                    Text { text: panel.s.prayerOverrides?.includes(prayerInput.name) ? "Manual" : "Rata-rata"; color:panel.muted; font.pixelSize:11 }
                                    ScheduleField {
                                        id: prayerInput
                                        property string name:parent.modelData
                                        saved: panel.s.prayer?.[name] ?? ""
                                        text:saved
                                        onSavedChanged: text=saved
                                        onEditingFinished: {
                                            if (text===saved) return
                                            if (!text || /^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(text)) { panel.send("prayer",name,text); if (!text) text=saved }
                                            else text=saved
                                        }
                                        placeholderText:"JJ:MM"
                                    }
                                }
                            }
                        }
                        Txt { Layout.topMargin: 10; font.bold: true; color: Theme.cyan; text: "Hari skill setiap minggu" }
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: ["Sen","Sel","Rab","Kam","Jum","Sab","Min"]
                                Btn {
                                    required property int index
                                    required property string modelData
                                    text:modelData
                                    Layout.fillWidth:true
                                    accent: !!panel.s.days?.includes(String(index))
                                    onClicked: panel.send("days","",String(index))
                                }
                            }
                        }
                        Btn {
                            text: panel.s.skill ? "Batalkan skill tanggal ini" : "Tambah skill tanggal ini"
                            Layout.fillWidth: true
                            onClicked: panel.send("skill")
                        }
                        RowLayout {
                            Layout.topMargin: 8
                            Layout.bottomMargin: 12
                            Txt { text:"Jam tenang"; color: Theme.cyan; font.bold: true }
                            ScheduleField {
                                slot: "quietStart"
                                saved: panel.s.quietStart ?? ""
                                onTimeEdited: value => panel.send("hour", slot, value)
                            }
                            Text { text:"–"; color: Theme.textSecondary }
                            ScheduleField {
                                slot: "quietEnd"
                                saved: panel.s.quietEnd ?? ""
                                onTimeEdited: value => panel.send("hour", slot, value)
                            }
                        }
                        RowLayout {
                            visible: panel.s.mode==="Deadline"
                            Txt { text:"Skill kembali" }
                            ScheduleField { id: resumeDay; Layout.preferredWidth: 134; placeholderText:"YYYY-MM-DD"; text:panel.s.resume ?? "" }
                            Btn { text:"Simpan"; onClicked:panel.send("deadline","",resumeDay.text) }
                        }

                    }
                    ColumnLayout {
                        visible: panel.tab===1
                        Txt { text: "Catatan TA"; font.pixelSize:20; color:Theme.cyan }
                        Note { field:"result"; placeholderText:"Hasil TA pagi" }
                        Note { field:"followResult"; placeholderText:"Hasil TA lanjutan" }
                        Note { field:"followQuestion"; placeholderText:"Catatan TA lanjutan" }
                        Note { field:"taQuestion"; placeholderText:"Apa yang masih membingungkan?" }
                        Note { field:"next"; placeholderText:"Langkah TA besok" }
                        Txt { text: "Jurnal lab"; font.pixelSize: 20; color: Theme.cyan }
                        Note { field:"labPrediction"; placeholderText:"Prediksi sebelum mencoba" }
                        Note { field:"labExperiment"; placeholderText:"Percobaan dan temuan" }
                        Note { field:"proof"; placeholderText:"Bukti praktik atau tautan repo" }
                        Repeater {
                            model: panel.journalList
                            ColumnLayout {
                                required property string modelData
                                Txt { text: parent.modelData }
                                Note { field: parent.modelData; placeholderText: "Tulis catatan…" }
                            }
                        }
                    }
                    ColumnLayout {
                        visible: panel.tab===2
                        Txt { text: (panel.s.name ?? "")+"  ·  "+(panel.s.task ?? ""); font.pixelSize: 19; color: Theme.cyan }
                        Repeater {
                            model: panel.targetsList
                            ColumnLayout {
                                required property string modelData
                                Task { field: parent.modelData; text: field.startsWith("Lab ") ? field+" mandiri dan write-up" : field }
                                Note { field: parent.modelData+"url"; visible: field.startsWith("Lab "); placeholderText: "Tautan write-up" }
                            }
                        }
                    }
                    ColumnLayout {
                        visible: panel.tab===3
                        spacing: 12
                        Txt { text: "Evaluasi  ·  "+(panel.s.stamp ?? ""); color:Theme.cyan }
                        Note { field:"weekly"; placeholderText:"Pekan ini · 3 hasil dan hal yang perlu dikurangi" }
                        Note { field:"monthly"; placeholderText:"Bulan ini · bukti dan rencana berikutnya" }
                        Repeater {
                            model: panel.yearList
                            ColumnLayout {
                                required property int index
                                required property string modelData
                                Txt { color: Theme.cyan; font.bold: true; text: Qt.locale("id_ID").monthName(parent.index)+"  /  "+parent.modelData.split("•")[0] }
                                Txt { text: parent.modelData.split("•")[1] ?? "" }
                            }
                        }
                        Btn { text: "Edit jadwal"; onClicked: Quickshell.execDetached(["xdg-open","/home/allkinn/.local/share/resolusi27/topik.txt"]) }
                        Btn { text: "Buka Proof of Skill"; onClicked: Quickshell.execDetached(["xdg-open","/home/allkinn/Proof of Skill_ Acuan Belajar Systems Engineering.pdf"]) }
                    }
                }
            }
            CyberBox {
                Layout.fillWidth: true
                id: metrics
                visible: panel.tab===0
                property bool expanded: false
                implicitHeight: expanded ? 167 : 50
                contentMargin: 0; cutSize: 10; accentLen: 14
                bgColor: Theme.glass ? Theme.withAlpha(Theme.bgPanelHover, Theme.animeNight ? 0.9 : 0.48) : "#081521"
                borderColor: Theme.glass ? Theme.glassBorder : "#14506a"
                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 7
                    RowLayout {
                        Layout.fillWidth: true
                        Txt { text: "Bukti 7 hari"; color: Theme.cyan; font.bold: true }
                        Txt { text: (panel.s.trend??[]).reduce((sum,d)=>sum+d.n,0)+" hasil"; horizontalAlignment: Text.AlignRight }
                        Text { text: metrics.expanded ? "▴" : "▾"; color:Theme.cyan; font.pixelSize:18 }
                    }
                    RowLayout {
                        visible: metrics.expanded
                        Layout.fillWidth: true
                        spacing: 10
                        Repeater {
                            model: 7
                            Column {
                                required property int index
                                property var day: panel.s.trend?.[index] ?? ({n:0,label:""})
                                Layout.fillWidth: true
                                Layout.preferredWidth: 1
                                spacing: 4
                                Txt { width:parent.width; horizontalAlignment:Text.AlignHCenter; text:parent.day.n; font.pixelSize:11; color:parent.day.n ? Theme.textMain : panel.muted }
                                Rectangle { width:parent.width; height:10; color:parent.day.n>=3 ? Theme.cyan : Theme.glass ? Theme.glassBorder : "#103447" }
                                Rectangle { width:parent.width; height:10; color:parent.day.n>=2 ? Theme.cyan : Theme.glass ? Theme.glassBorder : "#103447" }
                                Rectangle { width:parent.width; height:10; color:parent.day.n>=1 ? Theme.cyan : Theme.glass ? Theme.glassBorder : "#103447" }
                                Txt { width:parent.width; horizontalAlignment:Text.AlignHCenter; text:parent.day.label; color:parent.index===6 ? Theme.cyan : panel.muted; font.pixelSize:11 }
                            }
                        }
                    }
                    Txt { visible: metrics.expanded; text:(panel.s.today?"Hari ini ":"Hari itu ")+(panel.s.count??0)+"   ·   Minggu ini "+(panel.s.week??0)+"   ·   Bulan ini "+(panel.s.month??0); horizontalAlignment:Text.AlignHCenter; color:panel.muted; font.pixelSize:12 }
                }
                MouseArea {
                    anchors { left: parent.left; right: parent.right; top: parent.top }
                    height: 48
                    cursorShape: Qt.PointingHandCursor
                    onClicked: metrics.expanded = !metrics.expanded
                }
            }
            RowLayout {
                Txt { text: "Simpan otomatis"; color: panel.muted; font.pixelSize: Theme.animeNight ? 12 : 11 }
                Btn { text: panel.tab===4 ? "Kembali" : "Jadwal"; visible: !!panel.s.today || !!panel.s.future; onClicked: panel.tab=panel.tab===4 ? 0 : 4 }
            }
        }
    }
}
