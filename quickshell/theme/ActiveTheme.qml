pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root
    readonly property string directory: Quickshell.env("HOME") + "/.config/cyber-themes"
    readonly property FileView selection: FileView {
        path: root.directory + "/selected"
        watchChanges: true
        blockLoading: true
        onFileChanged: reload()
    }
    readonly property string selected: {
        const key = selection.text().trim()
        return /^[a-zA-Z0-9_-]+$/.test(key) ? key : "cyberbox"
    }
    readonly property FileView profile: FileView {
        path: root.directory + "/profiles/" + root.selected + ".json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
    }
    readonly property var data: {
        const source = profile.text()
        try {
            return JSON.parse(source)
        } catch (error) {
            console.warn("Profil tema tidak terbaca:", root.selected, error)
            return {}
        }
    }
    readonly property bool glass: data.glass === true
    readonly property string name: data.name || "CyberBox"
    readonly property bool animeNight: selected === "anime-night"
    readonly property int cardRadius: data.radius || 14
    readonly property real panelOpacity: animeNight ? 0.9 : 0.48
}
