import QtQuick
import ".." as Modules
import QtQuick.Layouts
import Quickshell.Services.UPower
import "../../core"

Item {
    id: panel
    signal closeRequested()
    readonly property var d: Battery.data
    readonly property string flow: Battery.charging ? "CHARGE RATE" : Battery.draining ? "POWER DRAW" : "BATTERY FLOW"
    readonly property string eta: {
        if (!d || (!Battery.charging && !Battery.draining)) return "AC connected"
        const limited = Battery.charging && d.end < 100
        const remaining = limited ? d.full * d.end / 100 - d.energy : Battery.draining ? d.energy : d.full - d.energy
        const seconds = !limited && d.seconds > 0 ? d.seconds : d.watts > 0 ? 3600 * remaining / d.watts : 0
        if (seconds <= 0) return "Estimating…"
        const m = Math.max(1, Math.round(seconds / 60))
        return "~" + Math.floor(m / 60) + "h " + (m % 60) + "m " + (Battery.draining ? "left" : "to " + d.end + "%")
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

    component LabelText: Text {
        font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
        font.pixelSize: 12
        color: Theme.textSecondary
        textFormat: Text.PlainText
    }
    component Action: Item {
        id: btn
        property string label
        property bool selected: false
        signal clicked()
        implicitHeight: 30
        implicitWidth: 70
        Modules.CyberBox {
            anchors.fill: parent
            anchors.margins: 1
            cutSize: 6
            accentLen: 6
            bgColor: Theme.withAlpha(Theme.cyan, btn.selected ? 0.17 : 0.035)
            borderColor: btn.selected ? Theme.cyan : Theme.borderDark
            accentColor: btn.selected ? Theme.cyanGlow : Theme.withAlpha(Theme.cyan, 0.5)
        }
        opacity: enabled ? 1 : 0.45
        LabelText {
            anchors.centerIn: parent
            text: btn.label
            color: btn.selected ? Theme.cyanGlow : Theme.textSecondary
            font.bold: btn.selected
        }
        MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: btn.clicked()
        }
    }
    component Header: RowLayout {
        property string label
        Layout.fillWidth: true
        spacing: 10
        LabelText {
            text: parent.label
            color: Theme.cyan
            font.pixelSize: 11
            font.letterSpacing: 1
            font.bold: true
        }
        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.borderDark }
    }
    component Metric: Item {
        property string label
        property string value
        Layout.fillWidth: true
        implicitHeight: 18
        LabelText { text: parent.label }
        LabelText { anchors.right: parent.right; text: parent.value; color: Theme.textMain; font.bold: true }
    }

    Flickable {
        anchors.fill: parent
        anchors.margins: 18
        clip: true
        contentWidth: width
        contentHeight: body.implicitHeight
        boundsBehavior: Flickable.StopAtBounds
        ColumnLayout {
            id: body
            width: parent.width
            spacing: 8
            RowLayout {
                spacing: 12
                LabelText { text: "\uf0e7"; font.family: Theme.iconFontFamily; font.pixelSize: 18; color: Theme.cyan }
                LabelText { text: "POWER MANAGEMENT"; color: Theme.cyan; font.pixelSize: 13; font.letterSpacing: 2 }
                Item { Layout.fillWidth: true }
                LabelText { text: "BAT0"; font.pixelSize: 11; color: Theme.textMuted }
                Action { label: "×"; implicitWidth: 30; implicitHeight: 25; onClicked: panel.closeRequested() }
            }
            Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.borderDark }
            RowLayout {
                spacing: 16
                Item {
                    implicitWidth: 130
                    implicitHeight: 130
                    Canvas {
                        anchors.fill: parent
                        property real progress: Battery.pct
                        property color accent: Battery.accent
                        property bool glass: Theme.glass
                        Behavior on progress { NumberAnimation { duration: 420 } }
                        onProgressChanged: requestPaint()
                        onAccentChanged: requestPaint()
                        onGlassChanged: requestPaint()
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.reset()
                            ctx.translate(65, 65)
                            const begin = Math.PI * 0.75, span = Math.PI * 1.5
                            for (let i = 0; !glass && i <= 50; ++i) {
                                const a = begin + i * span / 50
                                const r = i % 5 ? 60 : 57
                                ctx.strokeStyle = i * 2 <= progress ? accent : Theme.borderDark
                                ctx.lineWidth = 1.5
                                ctx.beginPath()
                                ctx.moveTo(r * Math.cos(a), r * Math.sin(a))
                                ctx.lineTo(64 * Math.cos(a), 64 * Math.sin(a))
                                ctx.stroke()
                            }
                            ctx.lineCap = glass ? "round" : "butt"
                            for (let j = 0; j < 2; ++j) {
                                ctx.beginPath()
                                ctx.strokeStyle = j ? accent : Theme.borderDark
                                ctx.lineWidth = 6
                                ctx.arc(0, 0, 51, begin, begin + span * (j ? progress / 100 : 1))
                                ctx.stroke()
                            }
                        }
                    }
                    LabelText {
                        anchors.centerIn: parent
                        text: Battery.pct + "%"
                        font.family: Theme.glass ? "Noto Sans" : "DSEG7 Classic"
                        font.weight: Theme.glass ? Font.DemiBold : Font.Normal
                        font.pixelSize: 22
                        color: Battery.accent
                    }
                    LabelText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 98
                        text: Battery.charging ? "\uf0e7" : "\uf241"
                        font.family: Theme.iconFontFamily
                        color: Battery.accent
                        font.pixelSize: 16
                    }
                }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    LabelText {
                        text: d ? d.status.toUpperCase() : "READING BAT0"
                        color: Battery.accent
                        font.bold: true
                        font.letterSpacing: 1
                    }
                    LabelText { text: panel.eta }
                    Metric { label: "Health"; value: d ? d.health.toFixed(1) + "%" : "—" }
                    Metric { label: "Cycles"; value: d ? d.cycles : "—" }
                    Metric { label: "Voltage"; value: d ? d.volts.toFixed(2) + " V" : "—" }
                    Metric { label: "Energy"; value: d ? d.energy.toFixed(1) + "/" + d.full.toFixed(1) + " Wh" : "—" }
                }
            }
            RowLayout {
                Header { label: panel.flow }
                LabelText {
                    text: "AVG " + (Battery.history.length ? (Battery.history.reduce((a, b) => a + b, 0) / Battery.history.length).toFixed(1) + " W" : "—")
                    font.pixelSize: 10
                }
                LabelText { color: Battery.accent; font.bold: true; text: d ? d.watts.toFixed(2) + " W" : "—" }
            }
            Modules.CyberBox {
                Layout.fillWidth: true
                implicitHeight: 74
                cutSize: 8
                accentLen: 10
                contentMargin: 3
                bgColor: Theme.bgCard
                borderColor: Theme.borderDark
                accentColor: Theme.withAlpha(Theme.cyan, 0.65)
                Canvas {
                    anchors.fill: parent
                    anchors.margins: 6
                    property var points: Battery.history
                    onPointsChanged: requestPaint()
                    property color gridColor: Theme.borderDark
                    onGridColorChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d")
                        ctx.reset()
                        ctx.strokeStyle = gridColor
                        ctx.lineWidth = 0.6
                        for (let i = 1; i < 4; i++) {
                            ctx.beginPath()
                            ctx.moveTo(0, height * i / 4)
                            ctx.lineTo(width, height * i / 4)
                            ctx.stroke()
                        }
                        if (!points.length) return
                        const peak = Math.max(5, Math.ceil(Math.max(...points) / 5) * 5)
                        const dx = width / 60
                        ctx.fillStyle = Battery.accent
                        for (let k = 0; k < points.length; k++) {
                            const h = Math.max(1, points[k] / peak * height)
                            ctx.fillRect(width - (points.length - k) * dx, height - h, dx - 2, h)
                        }
                    }
                }
            }
            Header { label: "POWER PROFILE" }
            RowLayout {
                spacing: 7
                Repeater {
                    model: [PowerProfile.PowerSaver, PowerProfile.Balanced, PowerProfile.Performance]
                    delegate: Action {
                        required property int index
                        required property int modelData
                        Layout.fillWidth: true
                        label: ["ECO", "BALANCED", "PERF"][index]
                        selected: PowerProfiles.profile === modelData
                        enabled: (!d || !d.holding) && (index !== 2 || PowerProfiles.hasPerformanceProfile)
                        onClicked: PowerProfiles.profile = modelData
                    }
                }
            }
            Header { label: "AUTOMATION" }
            RowLayout {
                LabelText { text: "Auto Saver  < 20%"; Layout.fillWidth: true }
                Action {
                    enabled: !!d
                    selected: !!d && d.auto
                    label: d && d.holding ? "ACTIVE" : selected ? "ON" : "OFF"
                    onClicked: Battery.toggleAuto()
                }
            }
            RowLayout {
                LabelText { text: "Charge limit"; Layout.fillWidth: true }
                Action {
                    enabled: !!d && d.supported && !Battery.changing
                    selected: !!d && d.limited
                    label: Battery.changing ? "…" : !d || !d.supported ? "N/A" : selected ? d.end + "%" : "OFF"
                    onClicked: Battery.toggleLimit()
                }
            }
            LabelText {
                Layout.fillWidth: true
                font.pixelSize: 11
                wrapMode: Text.Wrap
                color: Battery.message || (d && d.message) ? Theme.warning : Theme.textSecondary
                text: Battery.message || (d && d.message) || (d && d.supported ?
                    (d.limited ? "Resume below " + d.start + "%  /  stop at " + d.limit + "%" : "Enable to cap charging at " + d.limit + "%") : "Charge limit unavailable")
            }
        }
    }
}
