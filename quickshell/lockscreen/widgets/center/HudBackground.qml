import QtQuick
import QtQuick.Shapes
import "../../core"

// Latar HUD: navy gelap, logo Arch samar, cincin + crosshair, garis frame bawah.
Item {
    id: root

    property color accent: "#2aa2ff"
    property color bgTop: "#040d1a"
    property color bgBottom: "#01060d"
    property real focusY: height * 0.42     // titik pusat cincin/crosshair

    readonly property real cx: width / 2
    readonly property real outerR: height * 0.32
    readonly property real innerR: height * 0.21

    function a(alpha) { return Qt.rgba(accent.r, accent.g, accent.b, alpha) }

    // ---- dasar ----
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: root.bgTop }
            GradientStop { position: 1.0; color: root.bgBottom }
        }
    }

    // ---- glow tengah ----
    Shape {
        anchors.fill: parent
        ShapePath {
            strokeColor: "transparent"
            fillGradient: RadialGradient {
                centerX: root.cx; centerY: root.focusY
                centerRadius: root.height * 0.75
                focalX: centerX; focalY: centerY
                GradientStop { position: 0.0; color: Qt.rgba(0.05, 0.22, 0.45, 0.30) }
                GradientStop { position: 1.0; color: Qt.rgba(0.05, 0.22, 0.45, 0.0) }
            }
            startX: 0; startY: 0
            PathLine { x: root.width; y: 0 }
            PathLine { x: root.width; y: root.height }
            PathLine { x: 0; y: root.height }
            PathLine { x: 0; y: 0 }
        }
    }

    // ---- frame bawah: garis dengan takik tengah (chamfer 45 derajat) ----
    Shape {
        id: frame
        visible: !Theme.glass
        anchors.fill: parent
        readonly property real mx: root.width * 0.027
        readonly property real y0: root.height * 0.946
        readonly property real y1: root.height * 0.920
        readonly property real xa: root.width * 0.365
        readonly property real xb: root.width * 0.634
        readonly property real d: y0 - y1

        ShapePath {
            strokeColor: root.a(0.55); strokeWidth: 1; fillColor: "transparent"
            startX: frame.mx; startY: frame.y0
            PathLine { x: frame.xa; y: frame.y0 }
            PathLine { x: frame.xa + frame.d; y: frame.y1 }
            PathLine { x: frame.xb - frame.d; y: frame.y1 }
            PathLine { x: frame.xb; y: frame.y0 }
            PathLine { x: root.width - frame.mx; y: frame.y0 }
        }

        // aksen tebal di ujung kiri
        ShapePath {
            strokeColor: root.a(0.95); strokeWidth: 3; fillColor: "transparent"
            startX: frame.mx; startY: frame.y0 + 3
            PathLine { x: frame.mx + root.width * 0.016; y: frame.y0 + 3 }
        }

        // hatch ////// di kanan bawah
        ShapePath {
            id: hatch
            strokeColor: root.a(0.9); strokeWidth: 2; fillColor: "transparent"
            readonly property real hx: root.width - frame.mx - root.width * 0.039
            readonly property real hy: root.height * 0.9405
            readonly property real hs: root.width * 0.0054
            readonly property real hh: root.height * 0.013

            PathMultiline {
                paths: {
                    let r = [];
                    for (let i = 0; i < 8; i++) {
                        r.push([Qt.point(hatch.hx + i * hatch.hs, hatch.hy), Qt.point(hatch.hx + i * hatch.hs + hatch.hs * 0.8, hatch.hy - hatch.hh)]);
                    }
                    return r;
                }
            }
        }
    }

    // ---- deretan dash di bawah kolom password (shimmer pelan) ----
    Row {
        id: dashes
        visible: !Theme.glass
        x: root.cx - width / 2
        y: root.height * 0.89
        spacing: 7

        property int hi: 0
        SequentialAnimation on hi {
            loops: Animation.Infinite
            NumberAnimation { from: 0; to: 9; duration: 1800 }
            NumberAnimation { from: 9; to: 0; duration: 1800 }
        }

        Repeater {
            model: 10
            Rectangle {
                width: 22; height: 3
                color: Math.abs(index - dashes.hi) <= 1 ? root.a(1.0) : root.a(0.28)
                Behavior on color { ColorAnimation { duration: 300 } }
            }
        }
    }
}
