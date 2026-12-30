pragma Singleton
import QtQuick
import "./theme"

QtObject {
    readonly property string name: ActiveTheme.name
    readonly property var colors: ActiveTheme.data.colors?.lockscreen || {}
    readonly property bool glass: ActiveTheme.glass
    readonly property bool animeNight: ActiveTheme.animeNight
    readonly property int cardRadius: ActiveTheme.cardRadius
    readonly property color accent: colors.accent || "#d8ceff"
    readonly property color glassBorder: animeNight ? borderDark : Qt.rgba(1, 1, 1, 0.32)
    // ================= COLORS =================
    // Palet warna utama HUD Sci-Fi
    readonly property color cyan: colors.cyan || "#00d0ff"
    readonly property color cyanGlow: colors.cyanGlow || "#00e5ff"
    readonly property color borderDark: colors.borderDark || "#003b5c"

    // Warna Background
    readonly property color bgBase: colors.bgBase || "#050a10"
    readonly property color bgPanel: colors.bgPanel || "#cc050a10" // Transparent dark blue
    readonly property color bgPanelHover: colors.bgPanelHover || "#cc0a1524"

    // Warna Teks
    readonly property color textMain: colors.textMain || "#ffffff"
    readonly property color textMuted: colors.textMuted || "#6b87a3"

    // Warna Status (Untuk usage/baterai)
    readonly property color statusGood: colors.statusGood || "#00ff99"
    readonly property color statusWarn: colors.statusWarn || "#ffaa00"
    readonly property color statusCrit: colors.statusCrit || "#ff3366"

    // ================= TYPOGRAPHY =================
    // Ganti dengan font monospace atau sci-fi yang lu punya di Arch Linux
    readonly property string fontPrimary: "JetBrainsMono Nerd Font"

    readonly property int fontHuge: 80    // Jam utama
    readonly property int fontTitle: 20   // Header widget (System Info, Mpris)
    readonly property int fontBase: 13    // Teks normal
    readonly property int fontSmall: animeNight ? 12 : 11

    // ================= METRICS & LAYOUT =================
    readonly property int cutSize: 12     // Ukuran potongan chamfer standar
    readonly property int borderWidth: 1
    readonly property int spacingStd: 16  // Jarak antar elemen dalam widget
}
