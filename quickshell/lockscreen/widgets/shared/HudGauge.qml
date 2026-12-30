import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes

import "../../core"

RowLayout {
    id: g

    property string label: ""
    property string valueStr: ""
    property int glyph: 0
    property real ratio: 0
    property var history: []
    property int histLen: 24
    property real minRange: 10   // supaya fluktuasi kecil nggak jadi zig-zag liar

    readonly property real ringSize: 58
    readonly property real sparkW: 52
    readonly property real sparkH: 24

    Layout.fillWidth: true
    Layout.fillHeight: true
    Layout.preferredWidth: 1   // paksa kedua kolom grid sama lebar
    spacing: 12

    // ---- cincin ----
    Item {
        id: ring
        Layout.preferredWidth: g.ringSize
        Layout.preferredHeight: g.ringSize
        Layout.alignment: Qt.AlignVCenter

        property real shown: Math.min(Math.max(g.ratio, 0), 1)
        Behavior on shown { NumberAnimation { duration: 600; easing.type: Easing.OutCubic } }

        Shape {
            anchors.fill: parent
            layer.enabled: true
            layer.samples: 4

            ShapePath {
                strokeColor: Theme.borderDark
                strokeWidth: 4
                fillColor: "transparent"
                PathAngleArc {
                    centerX: g.ringSize / 2; centerY: g.ringSize / 2
                    radiusX: g.ringSize / 2 - 4; radiusY: g.ringSize / 2 - 4
                    startAngle: 0; sweepAngle: 360
                }
            }

            ShapePath {
                strokeColor: Theme.cyan
                strokeWidth: 4
                fillColor: "transparent"
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: g.ringSize / 2; centerY: g.ringSize / 2
                    radiusX: g.ringSize / 2 - 4; radiusY: g.ringSize / 2 - 4
                    startAngle: -90; sweepAngle: 360 * ring.shown
                }
            }
        }

        Text {
            anchors.centerIn: parent
            text: g.glyph > 0 ? String.fromCodePoint(g.glyph) : ""
            font.family: Theme.fontPrimary
            font.pixelSize: 20
            color: Theme.cyan
        }
    }

    // ---- label + nilai ----
    ColumnLayout {
        Layout.alignment: Qt.AlignVCenter
        spacing: 2

        Text {
            text: g.label
            font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
            font.pixelSize: Theme.fontSmall
            font.letterSpacing: 1
            color: Theme.cyan
        }
        Text {
            text: g.valueStr
            font.family: Theme.fontPrimary
            font.pixelSize: 22
            color: Theme.textMain
        }
    }

    Item { Layout.fillWidth: true }

    // ---- sparkline ----
    Shape {
        Layout.preferredWidth: g.sparkW
        Layout.preferredHeight: g.sparkH
        Layout.alignment: Qt.AlignVCenter
        opacity: 0.85
        layer.enabled: true
        layer.samples: 4

        ShapePath {
            strokeColor: Theme.cyan
            strokeWidth: 1.5
            fillColor: "transparent"
            joinStyle: ShapePath.RoundJoin
            PathPolyline { path: g.sparkPoints }
        }
    }

    readonly property var sparkPoints: {
        const n = g.history.length;
        if (n < 2) return [];
        let lo = Math.min.apply(null, g.history);
        let hi = Math.max.apply(null, g.history);
        if (hi - lo < g.minRange) {
            const mid = (hi + lo) / 2;
            lo = mid - g.minRange / 2;
            hi = mid + g.minRange / 2;
        }
        let pts = [];
        for (let i = 0; i < n; i++) {
            const x = (g.histLen - n + i) * g.sparkW / (g.histLen - 1);
            const y = g.sparkH - ((g.history[i] - lo) / (hi - lo)) * g.sparkH;
            pts.push(Qt.point(x, y));
        }
        return pts;
    }
}
