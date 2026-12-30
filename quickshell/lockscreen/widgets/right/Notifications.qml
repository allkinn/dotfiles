import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

import "../../core"
import "../shared"

CyberBox {
    id: root
    Layout.fillWidth: true
    // Layout.fillHeight ditentukan oleh shell.qml.

    // Aktifkan untuk membaca judul dan isi notifikasi di lock screen.
    // Ubah ke false bila ingin menyembunyikan isi notifikasi saat layar terkunci.
    property bool showContent: false
    property int maxItems: 99
    property string historyStatus: "Loading notifications..."
    property string lastSignature: ""
    property string removalStatus: ""

    function fieldValue(object, key, fallbackValue) {
        if (!object || object[key] === undefined || object[key] === null)
            return fallbackValue;

        const value = object[key];
        // dunstctl history mengemas sebagian nilai sebagai { type, data }.
        if (typeof value === "object" && value !== null && value.data !== undefined)
            return value.data;
        return value;
    }

    function textValue(object, key, fallbackValue) {
        const value = fieldValue(object, key, fallbackValue);
        return value === undefined || value === null ? fallbackValue : String(value);
    }

    function numberValue(object, key) {
        const value = Number(fieldValue(object, key, 0));
        return Number.isFinite(value) ? value : 0;
    }

    // busctl --json membungkus hasil `aa{sv}` jadi { data: [ [ {...}, {...} ] ] },
    // jadi daftar notifikasi ada satu tingkat lebih dalam. Ratakan dulu.
    function flatten(list) {
        let out = [];
        for (let i = 0; i < list.length; i++) {
            if (Array.isArray(list[i]))
                out = out.concat(flatten(list[i]));
            else
                out.push(list[i]);
        }
        return out;
    }

    // Dunst menyimpan body mentah (bisa berisi <b>..</b> dan &amp;). Tampilkan sebagai teks biasa.
    function plain(text) {
        return String(text)
            .replace(/<[^>]*>/g, "")
            .replace(/&lt;/g, "<")
            .replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"")
            .replace(/&#39;/g, "'")
            .replace(/&apos;/g, "'")
            .replace(/&amp;/g, "&")
            .trim();
    }

    function iconSrc(name) {
        if (!name || name.length === 0)
            return "";
        if (name.startsWith("/"))
            return "file://" + name;
        if (name.indexOf("://") > 0)
            return name;
        return Quickshell.iconPath(name, true);
    }

    function loadHistory(rawText) {
        let parsed;
        try {
            parsed = JSON.parse(rawText || "[]");
        } catch (error) {
            historyStatus = "Could not read Dunst history";
            console.warn("[Notifications] Failed to parse dunstctl history:", error);
            return;
        }

        let entries = [];
        const isNotification = value => value && typeof value === "object" &&
            (value.summary !== undefined || value.appname !== undefined);

        if (Array.isArray(parsed)) {
            entries = flatten(parsed);
        } else if (parsed && Array.isArray(parsed.history)) {
            entries = flatten(parsed.history);
        } else if (parsed && Array.isArray(parsed.data)) {
            entries = flatten(parsed.data);
        } else if (isNotification(parsed)) {
            // Some wrappers/versions may return a single notification object.
            entries = [parsed];
        } else if (parsed && typeof parsed === "object") {
            // Fallback for versions that wrap or key notifications by ID.
            entries = Object.values(parsed).filter(value => {
                if (Array.isArray(value))
                    return false;
                if (isNotification(value))
                    return true;
                return value && typeof value === "object" && isNotification(value.data);
            }).map(value => isNotification(value) ? value : value.data);
        }

        const rows = entries.map((entry, index) => ({
            id: textValue(entry, "id", String(index)),
            appName: textValue(entry, "appname", "").trim(),
            appIcon: textValue(entry, "icon_path", ""),
            summary: plain(textValue(entry, "summary", "")),
            body: plain(textValue(entry, "body", "")),
            timestamp: numberValue(entry, "timestamp"),
            originalIndex: index
        })).filter(row => row.summary.length > 0 || row.body.length > 0)
          .map(row => ({
              id: row.id,
              appName: row.appName.length > 0 ? row.appName : "Unknown app",
              appIcon: row.appIcon,
              summary: row.summary.length > 0 ? row.summary : row.body,
              body: row.summary.length > 0 ? row.body : "",
              timestamp: row.timestamp,
              originalIndex: row.originalIndex
          }));

        // Dunst timestamps are useful for ordering, but may not be wall-clock time.
        rows.sort((a, b) => {
            if (a.timestamp !== b.timestamp)
                return b.timestamp - a.timestamp;
            return a.originalIndex - b.originalIndex;
        });

        const limitedRows = rows.slice(0, root.maxItems);
        const signature = JSON.stringify(limitedRows.map(row => [
            row.id, row.appName, row.appIcon, row.summary, row.body, row.timestamp
        ]));

        if (signature === root.lastSignature) {
            historyStatus = limitedRows.length === 0
                ? "No notifications in history"
                : "History up to date";
            return;
        }

        root.lastSignature = signature;
        notifModel.clear();
        for (let i = 0; i < limitedRows.length; ++i) {
            const row = limitedRows[i];
            notifModel.append({
                notificationId: row.id,
                appName: row.appName,
                appIcon: row.appIcon,
                summary: row.summary,
                body: row.body
            });
        }

        historyStatus = limitedRows.length === 0
            ? "No notifications in history"
            : "Recent notifications";
    }

    function refreshHistory() {
        if (!historyProcess.running)
            historyProcess.running = true;
    }

    // Remove one item from Dunst's stored history. This does not register a
    // second notification server; Dunst remains the owner of the DBus service.
    function removeNotification(id) {
        const value = String(id || "").trim();
        if (!value.length || removalProcess.running)
            return;

        removalStatus = "";
        removalProcess.targetId = value;
        removalProcess.running = true;
    }

    ListModel {
        id: notifModel
    }

    Process {
        id: historyProcess
        command: ["dunstctl", "history"]

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0)
                root.historyStatus = "dunstctl error (exit " + exitCode + ")";
        }

        stdout: StdioCollector {
            id: historyOutput
            onStreamFinished: root.loadHistory(historyOutput.text)
        }

        stderr: StdioCollector {
            id: historyError
            onStreamFinished: {
                if (historyError.text && historyError.text.trim().length > 0)
                    console.warn("[Notifications] dunstctl:", historyError.text.trim());
            }
        }
    }

    Process {
        id: removalProcess
        property string targetId: ""
        command: ["dunstctl", "history-rm", targetId]

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.removalStatus = "Notification removed";
                // Force the model to accept the next snapshot even if Dunst's
                // history ordering/metadata is otherwise unchanged.
                root.lastSignature = "";
            } else {
                root.removalStatus = "Could not remove notification";
                console.warn("[Notifications] Could not remove Dunst history ID", targetId,
                             "(exit", exitCode + ")");
            }
            targetId = "";
            root.refreshHistory();
        }

        stderr: StdioCollector {
            id: removalError
            onStreamFinished: {
                if (removalError.text && removalError.text.trim().length > 0)
                    console.warn("[Notifications] history-rm:", removalError.text.trim());
            }
        }
    }

    // Refresh while the lock screen is open, without registering another
    // org.freedesktop.Notifications service. Dunst remains the sole daemon.
    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.refreshHistory()
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: 12

        PanelHeader {
            glyph: 0xF009A
            title: "NOTIFICATIONS"

            Rectangle {
                Layout.preferredWidth: countText.implicitWidth + 16
                Layout.preferredHeight: countText.implicitHeight + 8
                radius: 4
                color: Theme.borderDark

                Text {
                    id: countText
                    anchors.centerIn: parent
                    text: notifModel.count
                    font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                    font.pixelSize: Theme.fontSmall
                    font.bold: true
                    color: Theme.cyan
                }
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ListView {
                id: notifList
                anchors.fill: parent
                spacing: 14
                clip: true
                model: notifModel
                boundsBehavior: Flickable.StopAtBounds

                delegate: RowLayout {
                    id: notificationItem
                    required property string notificationId
                    required property string appName
                    required property string appIcon
                    required property string summary
                    required property string body

                    width: ListView.view.width
                    spacing: 10

                    Rectangle {
                        Layout.preferredWidth: 34
                        Layout.preferredHeight: 34
                        Layout.alignment: Qt.AlignTop
                        radius: Theme.animeNight ? Theme.cardRadius : 7
                        color: Theme.borderDark
                        border.width: 1
                        border.color: Theme.borderDark

                        Image {
                            id: notificationIcon
                            anchors.centerIn: parent
                            width: 23
                            height: 23
                            sourceSize: Qt.size(46, 46)
                            fillMode: Image.PreserveAspectFit
                            source: root.iconSrc(notificationItem.appIcon)
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: !notificationIcon.visible
                            text: String.fromCodePoint(0xF0A0A)
                            font.family: Theme.fontPrimary
                            font.pixelSize: 17
                            color: Theme.cyan
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                text: notificationItem.appName
                                font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                                font.pixelSize: Theme.fontSmall
                                font.bold: true
                                color: Theme.cyan
                                elide: Text.ElideRight
                            }

                        }

                        Text {
                            Layout.fillWidth: true
                            visible: root.showContent
                            text: notificationItem.summary
                            textFormat: Text.PlainText
                            font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                            font.pixelSize: Theme.fontBase
                            color: Theme.textMain
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: root.showContent && notificationItem.body.length > 0
                            text: notificationItem.body
                            textFormat: Text.PlainText
                            font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                            font.pixelSize: Theme.fontSmall
                            color: Theme.textMuted
                            wrapMode: Text.Wrap
                            maximumLineCount: 2
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: !root.showContent
                            text: "Notification content hidden"
                            font.family: Theme.fontPrimary
                            font.pixelSize: Theme.fontSmall
                            color: Theme.textMuted
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 25
                        Layout.preferredHeight: 25
                        Layout.alignment: Qt.AlignTop
                        radius: Theme.animeNight ? Theme.cardRadius : 6
                        color: removeMouse.containsMouse ? Theme.borderDark : "transparent"
                        border.width: 1
                        border.color: removeMouse.containsMouse ? Theme.cyan : Theme.borderDark
                        opacity: removalProcess.running ? 0.45 : 1.0

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            font.family: Theme.fontPrimary
                            font.pixelSize: 18
                            color: removeMouse.containsMouse ? Theme.cyan : Theme.textMuted
                        }

                        MouseArea {
                            id: removeMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            enabled: !removalProcess.running
                            onClicked: root.removeNotification(notificationItem.notificationId)
                        }
                    }
                }
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 6
                visible: notifModel.count === 0
                width: parent.width

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: String.fromCodePoint(0xF0A0A)
                    font.family: Theme.fontPrimary
                    font.pixelSize: 26
                    color: Theme.textMuted
                    opacity: 0.7
                }

                Text {
                    Layout.fillWidth: true
                    text: historyStatus
                    font.family: Theme.animeNight ? "Noto Sans" : Theme.fontPrimary
                    font.pixelSize: Theme.fontSmall
                    color: Theme.textMuted
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                }
            }
        }
    }

    Component.onCompleted: refreshHistory()
}
