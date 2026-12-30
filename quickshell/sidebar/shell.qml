import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "./common"

ShellRoot {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: panel
            property var modelData
            screen: modelData

            anchors {
                top: true
                left: true
                bottom: true
            }

            // Sits just under the bar, not overlapping it.
            margins.top: 0
            margins.bottom: 700

            implicitWidth: 260
            color: "transparent"
            exclusiveZone: 0
            focusable: true
            visible: false

            property bool expanded: false
            property real revealProgress: 0

            function setExpanded(value: bool): void {
                if (expanded === value) return;
                revealAnimation.stop();
                expanded = value;
                if (value) visible = true;
                revealAnimation.from = revealProgress;
                revealAnimation.to = value ? 1 : 0;
                revealAnimation.duration = value ? (Theme.animeNight ? 220 : 280) : 200;
                revealAnimation.start();
            }

            NumberAnimation {
                id: revealAnimation
                target: panel
                property: "revealProgress"
                easing.type: Easing.OutCubic
                onFinished: {
                    if (!panel.expanded) panel.visible = false;
                }
            }

            WlrLayershell.layer: WlrLayershell.Overlay
            WlrLayershell.namespace: "quickshell-sidebar"

            // Menu items — same shape as the old ArchButton dropdown.
            // Extend this freely; the sidebar has room to grow.
            property var menuItems: [
                {
                    label: "Settings",
                    icon: "\uf013",
                    action: function () {
                        panel.setExpanded(false);
                        settingsProc.running = true;
                    }
                },
                {
                    label: "App Launcher",
                    icon: "\uea6d",
                    action: function () {
                        rofiProc.running = true;
                    }
                },
                {
                    label: "Dashboard",
                    icon: "\uf3fd",
                    action: function () {
                        dashboardProc.running = true;
                    }
                }
            ]

            Process {
                id: settingsProc
                command: [Quickshell.env("HOME") + "/.config/quickshell/dashboard/scripts/toggle", "settings"]
            }
            Process { id: rofiProc; command: ["rofi", "-show", "drun"] }
            Process { id: dashboardProc; command: ["sh", "-c", "~/.config/quickshell/dashboard/scripts/toggle"] }

            // Lets the bar (a separate quickshell process) toggle this
            // window: `qs ipc -c sidebar call sidebar toggle`
            IpcHandler {
                target: "sidebar"
                function toggle(): void { panel.setExpanded(!panel.expanded); }
                function open(): void { panel.setExpanded(true); }
                function close(): void { panel.setExpanded(false); }
            }

            Rectangle {
                anchors.fill: parent
                anchors.margins: 8
                radius: Theme.animeNight ? Theme.cardRadius : Theme.glass ? 20 : 3
                color: Theme.withAlpha(Theme.bgBase, Theme.glass && !Theme.animeNight ? 0.5 : 0.92)
                border.width: 1
                border.color: Theme.glassBorder
                focus: true
                Keys.onEscapePressed: panel.setExpanded(false)
                opacity: panel.revealProgress
                enabled: panel.expanded
                transform: Translate {
                    x: -(panel.width + 8) * (1 - panel.revealProgress)
                }

                ColumnLayout {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 14
                    spacing: 8

                    // Menu items
                    Repeater {
                        model: panel.menuItems

                        Rectangle {
                            Layout.fillWidth: true
                            height: 38
                            radius: Theme.buttonRadius
                            color: itemArea.containsMouse
                                ? Theme.withAlpha(Theme.accent, 0.2)
                                : "transparent"

                            Behavior on color {
                                ColorAnimation { duration: 150 }
                            }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                Text {
                                    text: modelData.icon
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 13
                                    color: Theme.accent
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.label
                                    color: Theme.textPrimary
                                    font.family: Theme.glass ? "Noto Sans" : Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeNormal
                                }
                            }

                            MouseArea {
                                id: itemArea
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: modelData.action()
                            }
                        }
                    }
                }
            }

        }
    }
}
