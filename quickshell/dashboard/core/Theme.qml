pragma Singleton
import QtQuick
import "./theme"

QtObject {
    readonly property string name: ActiveTheme.name
    readonly property var colors: ActiveTheme.data.colors?.dashboard || {}
    // ================= COLORS =================
    // Namanya dipertahankan agar komponen lain yang mengacu ke Theme tetap aman.
    readonly property color cyan: colors.cyan || "#00d0ff"
    readonly property color cyanGlow: colors.cyanGlow || "#00e5ff"
    readonly property color cyanDim: colors.cyanDim || "#06141f"
    readonly property color accent: colors.accent || "#00d0ff"
    readonly property color gold: cyan  // aksen fallback cyan
    readonly property color goldBright: colors.goldBright || "#dfeeff"
    readonly property color goldDim: colors.goldDim || "#6d7a8c"
    readonly property color borderDark: colors.borderDark || "#003b5c"

    readonly property color bgBase: colors.bgBase || "#04080f"
    readonly property color bgPanel: colors.bgPanel || "#050b16"
    readonly property color bgPanelHover: colors.bgPanelHover || "#0a1524"
    readonly property color bgCard: colors.bgCard || "#03060b"

    readonly property color textMain: colors.textMain || "#f0f4f8"
    readonly property color textPrimary: textMain
    readonly property color textMuted: colors.textMuted || "#6b87a3"
    readonly property color textSecondary: colors.textSecondary || "#9db0c4"
    readonly property color textDim: colors.textDim || "#3a4a5a"

    readonly property color statusGood: colors.statusGood || "#00ff99"
    readonly property color success: statusGood
    readonly property color statusWarn: colors.statusWarn || "#ffaa00"
    readonly property color warning: statusWarn
    readonly property color statusCrit: colors.statusCrit || "#ff3366"
    readonly property color danger: statusCrit

    // Bentuk dan transparansi mengikuti profil tema aktif.
    readonly property bool glass: ActiveTheme.glass
    readonly property bool animeNight: ActiveTheme.animeNight
    readonly property int cardRadius: ActiveTheme.cardRadius
    readonly property real panelOpacity: ActiveTheme.panelOpacity
    readonly property color glassBase: bgBase
    readonly property real glassOpacity: 0.88
    readonly property color glassHighlight: Qt.rgba(0, 208, 255, 0.08)
    readonly property color glassBorder: animeNight ? borderDark : glass ? Qt.rgba(1, 1, 1, 0.32) : Qt.rgba(0, 208, 255, 0.28)

    // ================= TYPOGRAPHY =================
    readonly property string fontPrimary: "JetBrainsMono Nerd Font"
    readonly property string fontFamily: fontPrimary
    readonly property string iconFontFamily: "Symbols Nerd Font"

    readonly property int fontHuge: 80
    readonly property int fontTitle: 18
    readonly property int fontBase: 13
    readonly property int fontSmall: animeNight ? 12 : 11
    readonly property int fontTiny: animeNight ? 11 : 9
    readonly property int fontSizeTiny: fontTiny
    readonly property int fontSizeSmall: fontSmall
    readonly property int fontSizeNormal: fontBase
    readonly property int fontSizeLarge: fontTitle

    // ================= METRICS =================
    readonly property int radius: glass ? cardRadius : 6
    readonly property int buttonRadius: animeNight ? cardRadius : glass ? 12 : 3
    readonly property int radiusOuter: 0
    readonly property int radiusInner: 12
    readonly property int radiusPill: 7
    readonly property int barHeight: 50
    readonly property int barMargin: 4
    readonly property int barSideMargin: 14
    readonly property int barTopMargin: 8
    readonly property int sectionSpacing: 8
    readonly property int spacingStd: 14
    readonly property int cardInset: 10
    readonly property int edgeFade: 40

    function withAlpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
}
