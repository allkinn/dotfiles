import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Io
import Quickshell.Networking
import Quickshell.Bluetooth
import "../../core"
import ".." as Modules

Item {
    id: panel
    required property bool bluetooth
    required property var wifi
    required property var adapter
    signal closeRequested()
    property var selected: null
    property string notice: ""
    property string stage: ""
    property string code: ""
    property bool retryPassword: false
    readonly property bool powered: bluetooth ? !!adapter && adapter.enabled : Networking.wifiEnabled
    readonly property bool enteringPin: stage === "pin" || stage === "passkey"
    readonly property bool confirming: stage === "confirm" || stage === "authorize"
    readonly property bool personal: !bluetooth && !!selected &&
        [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(selected.security)
    readonly property bool password: personal && !selected.connected && (!selected.known || retryPassword)
    readonly property bool advanced: !bluetooth && !!selected && !selected.known && !personal &&
        ![WifiSecurityType.Open, WifiSecurityType.Owe].includes(selected.security)
    readonly property bool busy: !!selected && (bluetooth ?
        [BluetoothDeviceState.Connecting, BluetoothDeviceState.Disconnecting].includes(selected.state) : selected.stateChanging)
    readonly property var entries: {
        if (!powered) return []
        const source = bluetooth ? adapter.devices.values : wifi ? wifi.networks.values : []
        return source.filter(d => bluetooth || !!d.name).sort((a,b) =>
            Number(b.connected) - Number(a.connected) ||
            (bluetooth ? Number(b.paired) - Number(a.paired) : Number(b.known) - Number(a.known)) ||
            a.name.localeCompare(b.name))
    }

    Modules.CyberBox {
        anchors.fill: parent
        anchors.margins: 1
        cutSize: 14
        accentLen: 30
    }
    focus: true
    Keys.onEscapePressed: closeRequested()
    Component.onCompleted: forceActiveFocus()
    onSelectedChanged: {
        secret.clear()
        retryPassword = false
        notice = ""
        if (password) secret.forceActiveFocus()
    }
    onPoweredChanged: if (!powered) selected = null
    onPasswordChanged: {
        if (password) secret.forceActiveFocus()
        else if (!enteringPin) secret.clear()
    }
    onEntriesChanged: if (selected && !entries.includes(selected)) selected = null

    Binding {
        target: panel.wifi
        property: "scannerEnabled"
        when: !panel.bluetooth && !!panel.wifi && panel.powered
        value: true
        restoreMode: Binding.RestoreBindingOrValue
    }
    Binding {
        target: panel.adapter
        property: "discovering"
        when: panel.bluetooth && panel.powered
        value: true
        restoreMode: Binding.RestoreBindingOrValue
    }

    Connections {
        target: panel.bluetooth ? null : panel.selected
        ignoreUnknownSignals: true
        function onConnectionFailed(reason) {
            panel.notice = "Gagal terhubung. Cek jaringan atau kata sandi."
            panel.retryPassword = true
        }
    }

    function settings() {
        Quickshell.execDetached([bluetooth ? "blueman-manager" : "nm-connection-editor"])
        closeRequested()
    }

    function act() {
        const d = selected
        if (!d || (busy && !pairing.running)) return
        notice = ""
        if (bluetooth) {
            if (pairing.running) {
                if (enteringPin || confirming) {
                    if (enteringPin && !secret.text.length) return
                    pairing.write((confirming ? "yes" : secret.text) + "\n")
                    secret.clear()
                    stage = "waiting"
                }
            } else if (d.connected) d.disconnect()
            else if (d.paired) d.connect()
            else {
                stage = "waiting"
                pairing.command = ["python3", "-u", Quickshell.shellPath("pair.py"), d.dbusPath]
                pairing.running = true
            }
        } else if (d.connected) d.disconnect()
        else if (advanced) settings()
        else if (password) {
            if (!secret.text.length) return
            d.connectWithPsk(secret.text)
            secret.clear()
        } else d.connect()
    }

    Process {
        id: pairing
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                const response = JSON.parse(line)
                panel.code = response.text
                panel.stage = response.kind
                if (panel.enteringPin) secret.forceActiveFocus()
            }
        }
        onExited: exitCode => {
            const paired = panel.stage === "paired"
            panel.stage = ""
            panel.code = ""
            secret.clear()
            panel.notice = paired ? "Pairing berhasil." : "Pairing gagal atau dibatalkan."
            if (paired && panel.selected && !panel.selected.connected) panel.selected.connect()
        }
    }
    Component.onDestruction: {
        if (pairing.running && selected && selected.pairing) selected.cancelPair()
    }

    component Caption: Text {
        textFormat: Text.PlainText
        font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
        font.pixelSize: 12
        color: Theme.textSecondary
        elide: Text.ElideRight
        maximumLineCount: 1
    }
    component Action: Item {
        id: key
        property alias label: title.text
        property color accent: Theme.cyan
        signal clicked()
        implicitWidth: title.implicitWidth + 22
        implicitHeight: 28
        opacity: enabled ? 1 : 0.5
        Modules.CyberBox {
            anchors.fill: parent
            anchors.margins: 1
            cutSize: 6
            accentLen: 6
            bgColor: Theme.withAlpha(key.accent, 0.08)
            borderColor: Theme.withAlpha(key.accent, 0.38)
            accentColor: key.accent
        }
        Caption {
            id: title
            anchors.centerIn: parent
            color: key.accent
            font.bold: true
            text: ""
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: key.clicked()
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 10
        RowLayout {
            spacing: 12
            Caption {
                text: panel.bluetooth ? "\uf294" : "\uf1eb"
                font.family: Theme.iconFontFamily
                color: Theme.cyan
                font.pixelSize: 18
            }
            Caption {
                Layout.fillWidth: true
                text: panel.bluetooth ? "BLUETOOTH" : "WI-FI"
                color: Theme.cyan
                font.letterSpacing: 2
                font.pixelSize: 13
            }
            Action {
                label: panel.powered ? "ON" : "OFF"
                accent: panel.powered ? Theme.statusGood : Theme.textMuted
                enabled: !pairing.running && (panel.bluetooth ? !!panel.adapter : Networking.wifiHardwareEnabled)
                onClicked: {
                    if (panel.bluetooth) panel.adapter.enabled = !panel.powered
                    else Networking.wifiEnabled = !panel.powered
                }
            }
            Action { label: "×"; implicitWidth: 30; implicitHeight: 25; onClicked: panel.closeRequested() }
        }
        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.borderDark }
        Caption {
            Layout.fillWidth: true
            text: !panel.powered ? "Radio nonaktif atau tidak tersedia" :
                panel.entries.length + (panel.bluetooth ? " perangkat" : " jaringan") + "  ·  Klik ganda untuk sambung atau putus"
        }
        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: 5
            boundsBehavior: Flickable.StopAtBounds
            model: panel.entries
            ScrollBar.vertical: ScrollBar { }
            Caption {
                anchors.centerIn: parent
                visible: !list.count && panel.powered
                text: "Mencari…"
            }
            delegate: Item {
                required property var modelData
                readonly property bool chosen: modelData === panel.selected
                width: list.width - 9
                height: 49
                Modules.CyberBox {
                    anchors.fill: parent
                    anchors.margins: 1
                    cutSize: 8
                    accentLen: 9
                    bgColor: Theme.glass ? Theme.withAlpha(chosen ? Theme.accent : Theme.bgPanelHover, 0.3)
                                         : chosen ? Theme.cyanDim : Theme.bgCard
                    borderColor: chosen ? Theme.accent : Theme.glass ? Theme.glassBorder : Theme.borderDark
                    accentColor: chosen ? Theme.cyanGlow : modelData.connected ? Theme.statusGood : Theme.borderDark
                }
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    ColumnLayout {
                        spacing: 2
                        Layout.fillWidth: true
                        Caption {
                            Layout.fillWidth: true
                            text: modelData.name || (panel.bluetooth ? modelData.address : "Wi-Fi")
                            color: Theme.textMain
                            font.bold: true
                        }
                        Caption {
                            Layout.fillWidth: true
                            font.pixelSize: 11
                            color: modelData.connected ? Theme.statusGood : Theme.textSecondary
                            text: modelData.connected ? "Terhubung" : panel.bluetooth ?
                                (modelData.paired ? "Paired" : "Belum dipasangkan") :
                                (modelData.known ? "Tersimpan  /  " : "") + WifiSecurityType.toString(modelData.security)
                        }
                    }
                    Caption {
                        color: Theme.cyan
                        text: panel.bluetooth ? (modelData.batteryAvailable ? Math.round(modelData.battery * 100) + "%" : "›")
                            : Math.round(modelData.signalStrength * 100) + "%"
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: !pairing.running
                    onClicked: panel.selected = modelData
                    onDoubleClicked: mouse => {
                        mouse.accepted = true
                        if (pairing.running || !panel.powered) return
                        panel.selected = modelData
                        if (panel.busy) return
                        if (panel.password && !secret.text.length) {
                            secret.forceActiveFocus()
                            return
                        }
                        panel.act()
                    }
                }
            }
        }
        Caption {
            visible: !!panel.selected
            Layout.fillWidth: true
            color: Theme.textMain
            text: panel.selected ? panel.selected.name : ""
        }
        Caption {
            Layout.fillWidth: true
            visible: !!text
            wrapMode: Text.Wrap
            maximumLineCount: 3
            color: Theme.statusWarn
            text: panel.stage === "display" ? "Ketik di perangkat: " + panel.code :
                panel.stage === "confirm" ? "Angka di kedua perangkat sama?  " + panel.code :
                panel.stage === "authorize" ? "Izinkan koneksi? " + panel.code :
                panel.stage === "waiting" ? "Menunggu perangkat…" : panel.notice
        }
        TextField {
            id: secret
            Layout.fillWidth: true
            visible: panel.password || panel.enteringPin
            enabled: !panel.busy || panel.enteringPin
            echoMode: TextInput.Password
            inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
            maximumLength: panel.stage === "passkey" ? 6 : panel.enteringPin ? 16 : 64
            placeholderText: panel.enteringPin ? "PIN Bluetooth" : "Kata sandi Wi-Fi"
            placeholderTextColor: Theme.textMuted
            color: Theme.textMain
            font.family: Theme.fontFamily
            font.pixelSize: 13
            padding: 9
            background: Modules.CyberBox {
                bgColor: Theme.bgCard
                borderColor: secret.activeFocus ? Theme.cyan : Theme.borderDark
                cutSize: 7
                accentLen: 10
            }
            onAccepted: panel.act()
        }
        RowLayout {
            Action {
                label: pairing.running ? "Batal" : "Pengaturan"
                onClicked: {
                    if (pairing.running) {
                        if (panel.selected) panel.selected.cancelPair()
                        pairing.running = false
                    } else panel.settings()
                }
            }
            Action {
                visible: panel.personal && panel.selected.known && !panel.selected.connected && !panel.password
                label: "Password"
                enabled: !panel.busy
                onClicked: {
                    panel.retryPassword = true
                    secret.forceActiveFocus()
                }
            }
            Item { Layout.fillWidth: true }
            Action {
                visible: !!panel.selected
                enabled: pairing.running ? panel.confirming || panel.enteringPin : !panel.busy
                label: !panel.selected ? "" : panel.busy && !pairing.running ? "Proses…" :
                    panel.confirming ? "Ya, izinkan" : panel.enteringPin ? "Kirim" :
                    pairing.running ? "Pairing…" : panel.selected.connected ? "Putuskan" :
                    panel.advanced ? "Atur profil" : panel.bluetooth && !panel.selected.paired ? "Pair" : "Hubungkan"
                onClicked: panel.act()
            }
        }
    }
}
