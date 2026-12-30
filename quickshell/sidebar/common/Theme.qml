pragma Singleton
import QtQuick
import "./theme"

QtObject {
    // ── Glass surface ──────────────────────────────────────────
    readonly property bool glass: ActiveTheme.glass
    readonly property var colors: ActiveTheme.data.colors?.dashboard || {}
    readonly property color bgBase: colors.bgBase || "#04080f"
    readonly property int buttonRadius: glass ? 12 : 3
    readonly property real glassOpacity: 0.55
    readonly property color glassHighlight: Qt.rgba(1, 1, 1, 0.05)
    readonly property color glassBorder: ActiveTheme.animeNight ? colors.borderDark : glass ? Qt.rgba(1, 1, 1, 0.32) : accent
    readonly property bool animeNight: ActiveTheme.animeNight
    readonly property int cardRadius: ActiveTheme.cardRadius

    // ── Gold accent family ─────────────────────────────────────
    readonly property color accent: colors.accent || "#00d0ff"
    readonly property color goldBright: "#f2ce6b"
    readonly property color goldDim: "#8a7233"

    // ── Text ────────────────────────────────────────────────────
    readonly property color textPrimary: colors.textMain || "#f0f4f8"
    readonly property color textSecondary: "#a89a7c"
    readonly property color textMuted: "#6e644f"

    // ── Status ──────────────────────────────────────────────────
    readonly property color danger: "#e0685a"
    readonly property color success: "#8fd19e"
    readonly property color warning: "#e0b95a"

    // ── Shape ───────────────────────────────────────────────────
    readonly property int radiusOuter: 20
    readonly property int radiusInner: 12
    readonly property int radiusPill: 999

    // ── Metrics ─────────────────────────────────────────────────
    readonly property int barHeight: 42
    readonly property int barMargin: 8
    readonly property int sectionSpacing: 10

    // ── Type ────────────────────────────────────────────────────
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property string iconFontFamily: "Symbols Nerd Font"
    readonly property int fontSizeTiny: 9
    readonly property int fontSizeSmall: 11
    readonly property int fontSizeNormal: 12
    readonly property int fontSizeLarge: 15

    // ── Helpers ─────────────────────────────────────────────────
    function withAlpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
}
