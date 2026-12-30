import QtQuick

// Standalone looping GIF/WebP visual for the lock screen.
// Source and scaling live here; shell.qml only positions this component.
Item {
    id: root

    // Resolved relative to this file:
    // lock/widgets/center/LoopAnimation.qml -> lock/assets/images/loop.webp
    property url source: Qt.resolvedUrl("../../assets/images/loop.webp")

    // Reference design is 1080 px tall. The component scales itself on other screens.
    property real designSize: 360
    property real scaleFactor: 1.0
    readonly property real screenScale: parent && parent.height > 0
                                        ? parent.height / 1080.0
                                        : 1.0

    readonly property bool ready: animation.status === Image.Ready

    width: designSize * screenScale * scaleFactor
    height: designSize * screenScale * scaleFactor
    visible: ready

    AnimatedImage {
        id: animation
        anchors.fill: parent
        source: root.source
        fillMode: Image.PreserveAspectFit
        smooth: true
        cache: true

        playing: root.visible

        onStatusChanged: {
            if (status === Image.Error) {
                console.warn("[LoopAnimation] Failed to load animation:", root.source)
            }
        }
    }
}
