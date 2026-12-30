import QtQuick
import QtQuick.Layouts
import "../../core"

ColumnLayout {
    id: root

    // Set uiScale from shell.qml (uiScale: scene.u) for display-aware sizing.
    property real uiScale: 1.0
    property bool use24Hour: false
    property string digitalFontFamily: "DSEG7 Classic"

    property string hourText: "08"
    property string minuteText: "41"
    property string secondText: "00"
    property string periodText: "AM"
    property string dayText: "SATURDAY"
    property string dateText: "OCT 24, 2026"
    property string glassDate: ""
    property string dayPhase: "night"
    property bool colonPhase: true

    readonly property color phaseColor: {
        if (dayPhase === "morning") return "#FFB454"
        if (dayPhase === "day") return "#FFD166"
        if (dayPhase === "evening") return "#FF8A65"
        return "#8CC8FF"
    }

    // Generated icon assets; paths are relative to widgets/center/HudClock.qml.
    readonly property url phaseIconSource: {
        if (dayPhase === "morning")
            return Qt.resolvedUrl("../../assets/icons/clock/sunrise.png")
        if (dayPhase === "day")
            return Qt.resolvedUrl("../../assets/icons/clock/day.png")
        if (dayPhase === "evening")
            return Qt.resolvedUrl("../../assets/icons/clock/sunset.png")
        return Qt.resolvedUrl("../../assets/icons/clock/night.png")
    }

    implicitWidth: 330 * uiScale
    spacing: Theme.glass ? 0 : 32 * uiScale

    function refreshClock() {
        const now = new Date()
        const hour24 = now.getHours()

        if (root.use24Hour) {
            root.hourText = hour24 < 10 ? "0" + hour24 : String(hour24)
            root.periodText = ""
        } else {
            const h12 = hour24 % 12 === 0 ? 12 : hour24 % 12
            root.hourText = h12 < 10 ? "0" + h12 : String(h12)
            root.periodText = hour24 < 12 ? "AM" : "PM"
        }

        const minute = now.getMinutes()
        const second = now.getSeconds()
        root.minuteText = minute < 10 ? "0" + minute : String(minute)
        root.secondText = second < 10 ? "0" + second : String(second)
        root.dayText = Qt.formatDateTime(now, "dddd").toUpperCase()
        root.dateText = Qt.formatDateTime(now, "MMM dd, yyyy").toUpperCase()
        if (Theme.glass)
            root.glassDate = Qt.locale("id_ID").toString(now, "dddd, d MMMM yyyy")

        // Use the system's local clock to choose the day-phase icon.
        if (hour24 >= 5 && hour24 < 10)
            root.dayPhase = "morning"
        else if (hour24 >= 10 && hour24 < 14)
            root.dayPhase = "day"
        else if (hour24 >= 14 && hour24 < 18)
            root.dayPhase = "evening"
        else
            root.dayPhase = "night"
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.refreshClock()
    }

    Timer {
        interval: 520
        running: !Theme.glass
        repeat: true
        onTriggered: root.colonPhase = !root.colonPhase
    }

    Component.onCompleted: refreshClock()

    ColumnLayout {
        visible: Theme.animeNight
        Layout.alignment: Qt.AlignHCenter
        spacing: 6 * root.uiScale

        component NightDigit: Text {
            font.family: Theme.fontPrimary
            font.pixelSize: 96 * root.uiScale
            font.weight: Font.DemiBold
            font.letterSpacing: -3 * root.uiScale
        }

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: nightTime.implicitWidth
            implicitHeight: nightTime.implicitHeight
            Row {
                id: nightTime
                NightDigit { text: root.hourText; color: Theme.textMain }
                NightDigit { text: ":"; color: Theme.accent }
                NightDigit { id: nightMinutes; text: root.minuteText; color: Theme.cyanGlow }
            }
            Text {
                anchors.left: nightTime.right
                anchors.leftMargin: 14 * root.uiScale
                y: nightMinutes.baselineOffset - baselineOffset
                text: root.secondText
                color: Theme.statusCrit
                font.family: Theme.fontPrimary
                font.pixelSize: 24 * root.uiScale
                font.weight: Font.Medium
            }
        }

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredWidth: nightTime.width
            Layout.preferredHeight: Math.max(1, root.uiScale)
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0; color: "transparent" }
                GradientStop { position: 0.25; color: Theme.cyan }
                GradientStop { position: 0.75; color: Theme.accent }
                GradientStop { position: 1; color: "transparent" }
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 9 * root.uiScale
            Image {
                source: root.phaseIconSource
                Layout.preferredWidth: 34 * root.uiScale
                Layout.preferredHeight: 34 * root.uiScale
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }
            Text {
                text: root.glassDate
                color: Theme.textMain
                font.family: "Noto Sans"
                font.pixelSize: 19 * root.uiScale
                font.weight: Font.Medium
                font.letterSpacing: 0.4 * root.uiScale
            }
        }
    }

    ColumnLayout {
        visible: Theme.glass && !Theme.animeNight
        Layout.alignment: Qt.AlignHCenter
        spacing: 4 * root.uiScale

        Text {
            id: glassTime
            Layout.alignment: Qt.AlignHCenter
            text: root.hourText + ":" + root.minuteText
            color: Theme.textMain
            font.family: "Noto Sans"
            font.pixelSize: 96 * root.uiScale
            font.weight: Font.DemiBold
            font.letterSpacing: -2 * root.uiScale

            Text {
                anchors.left: parent.right
                anchors.leftMargin: 12 * root.uiScale
                anchors.baseline: parent.baseline
                text: root.secondText
                color: Theme.cyan
                font.family: "Noto Sans"
                font.pixelSize: 26 * root.uiScale
                font.weight: Font.Medium
            }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 10 * root.uiScale
            Image {
                source: root.phaseIconSource
                Layout.preferredWidth: 36 * root.uiScale
                Layout.preferredHeight: 36 * root.uiScale
                Layout.alignment: Qt.AlignVCenter
                fillMode: Image.PreserveAspectFit
                mipmap: true
            }
            Text {
                Layout.alignment: Qt.AlignVCenter
                text: root.glassDate
                color: Theme.textMain
                font.family: "Noto Sans"
                font.pixelSize: 19 * root.uiScale
                font.weight: Font.Medium
            }
        }
    }

    RowLayout {
        id: clockFace
        visible: !Theme.glass
        Layout.alignment: Qt.AlignHCenter
        spacing: 10 * root.uiScale

        ColumnLayout {
            id: hourStack
            Layout.alignment: Qt.AlignVCenter
            spacing: 0

            Text {
                text: root.hourText
                color: Theme.textMain
                font.family: root.digitalFontFamily
                font.pixelSize: 82 * root.uiScale
                font.weight: Font.Normal
                font.letterSpacing: 0.4 * root.uiScale
                renderType: Text.NativeRendering
                Layout.alignment: Qt.AlignRight
            }

            // Text {
            //     text: root.periodText
            //     visible: !root.use24Hour
            //     color: root.phaseColor
            //     font.family: Theme.fontPrimary
            //     font.pixelSize: 9 * root.uiScale
            //     font.weight: Font.DemiBold
            //     font.letterSpacing: 2.2 * root.uiScale
            //     Layout.alignment: Qt.AlignRight
            //     Layout.topMargin: -3 * root.uiScale
            // }
        }

        // Animated colon keeps the visual connection between the compact and large digits.
        Item {
            id: colonIcon
            Layout.preferredWidth: 8 * root.uiScale
            Layout.preferredHeight: 36 * root.uiScale
            Layout.alignment: Qt.AlignVCenter

            Column {
                anchors.centerIn: parent
                spacing: 20 * root.uiScale

                Repeater {
                    model: 2
                    delegate: Rectangle {
                        required property int index
                        width: 5 * root.uiScale
                        height: 5 * root.uiScale
                        radius: width / 2
                        color: Theme.cyanGlow
                        opacity: (index === 0 ? root.colonPhase : !root.colonPhase) ? 1.0 : 0.32
                        scale: (index === 0 ? root.colonPhase : !root.colonPhase) ? 1.15 : 0.82
                        Behavior on opacity {
                            NumberAnimation { duration: 240; easing.type: Easing.InOutQuad }
                        }
                        Behavior on scale {
                            NumberAnimation { duration: 240; easing.type: Easing.InOutQuad }
                        }
                    }
                }
            }
        }

        ColumnLayout {
            id: minuteSecondStack
            Layout.alignment: Qt.AlignVCenter
            spacing: 12 * root.uiScale

            Text {
                text: root.minuteText
                color: Theme.cyanGlow
                font.family: root.digitalFontFamily
                font.pixelSize: 41 * root.uiScale
                font.weight: Font.Normal
                font.letterSpacing: 0.4 * root.uiScale
                renderType: Text.NativeRendering
                Layout.alignment: Qt.AlignLeft
            }

            RowLayout {
                spacing: 4 * root.uiScale
                Layout.alignment: Qt.AlignLeft
                Text {
                    text: root.secondText
                    color: Theme.textMuted
                    font.family: root.digitalFontFamily
                    font.pixelSize: 29 * root.uiScale
                    font.weight: Font.Normal
                    font.letterSpacing: 0.3 * root.uiScale
                    renderType: Text.NativeRendering
                }
                Text {
                    text: root.periodText
                    visible: !root.use24Hour
                    color: root.phaseColor
                    font.family: Theme.fontPrimary
                    font.pixelSize: 9 * root.uiScale
                    font.weight: Font.DemiBold
                    font.letterSpacing: 2.2 * root.uiScale
                }
            }
        }

        // Generated artwork imported from assets; dimensions and placement match the original Canvas.
        Image {
            id: phaseIcon
            source: root.phaseIconSource
            Layout.preferredWidth: 120 * root.uiScale
            Layout.preferredHeight: 120 * root.uiScale
            Layout.alignment: Qt.AlignVCenter
            fillMode: Image.PreserveAspectFit
            smooth: true
            mipmap: true
            asynchronous: true
            sourceSize.width: 256
            sourceSize.height: 256
            opacity: root.colonPhase ? 1.0 : 0.78
            scale: root.colonPhase ? 1.0 : 0.95
            rotation: root.dayPhase === "day" ? (root.colonPhase ? 3 : -3) : 0

            Behavior on opacity {
                NumberAnimation { duration: 300; easing.type: Easing.InOutSine }
            }
            Behavior on scale {
                NumberAnimation { duration: 300; easing.type: Easing.InOutSine }
            }
            Behavior on rotation {
                NumberAnimation { duration: 520; easing.type: Easing.InOutSine }
            }
        }
    }

    // Compact date line remains below the time composition.
    RowLayout {
        id: dateLine
        visible: !Theme.glass
        Layout.alignment: Qt.AlignHCenter
        Layout.topMargin: 1 * root.uiScale
        spacing: 8 * root.uiScale

        Rectangle {
            Layout.preferredWidth: 30 * root.uiScale
            Layout.preferredHeight: 2 * root.uiScale
            color: Theme.cyan
            opacity: 0.68
        }

        Text {
            text: root.dayText
            color: Theme.cyan
            font.family: Theme.fontPrimary
            font.pixelSize: 20 * root.uiScale
            font.weight: Font.DemiBold
            font.letterSpacing: 1 * root.uiScale
        }

        Rectangle {
            Layout.preferredWidth: 2 * root.uiScale
            Layout.preferredHeight: 14 * root.uiScale
            color: Theme.borderDark
        }

        Text {
            text: root.dateText
            color: Theme.textMuted
            font.family: Theme.fontPrimary
            font.pixelSize: 12 * root.uiScale
            font.weight: Font.Medium
            font.letterSpacing: 1.0 * root.uiScale
        }

        Rectangle {
            Layout.preferredWidth: 30 * root.uiScale
            Layout.preferredHeight: 2 * root.uiScale
            color: Theme.cyan
            opacity: 0.68
        }
    }
}
