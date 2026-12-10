pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // Legacy compatibility tokens
    readonly property int barHeight: Config.collapsedHeight
    readonly property int radius: Config.appearancePanelRadius
    readonly property int panelRadius: Config.appearancePanelRadius
    readonly property int padding: Config.innerPadding
    readonly property real fontScale: Config.appearanceFontScale
    readonly property string _systemFontFamily: Qt.fontFamilies().indexOf("Inter") !== -1
        ? "Inter"
        : (Qt.fontFamilies().indexOf("Adwaita Sans") !== -1 ? "Adwaita Sans" : "Liberation Sans")
    readonly property string fontFamily: {
        const pref = Config.appearanceFontFamily
        if (pref === "Inter") {
            return Qt.fontFamilies().indexOf("Inter") !== -1 ? "Inter" : _systemFontFamily
        }
        if (pref === "JetBrains Mono") {
            if (Qt.fontFamilies().indexOf("JetBrains Mono") !== -1) return "JetBrains Mono"
            if (Qt.fontFamilies().indexOf("JetBrainsMono Nerd Font") !== -1) return "JetBrainsMono Nerd Font"
            return _systemFontFamily
        }
        if (pref === "Noto Sans") {
            return Qt.fontFamilies().indexOf("Noto Sans") !== -1 ? "Noto Sans" : _systemFontFamily
        }
        return _systemFontFamily
    }
    readonly property string iconFontFamily: "JetBrainsMono Nerd Font"
    readonly property var fonts: ({
        ui: fontFamily,
        icon: iconFontFamily
    })
    readonly property QtObject colors: QtObject {
        readonly property color bg: root.bg
        readonly property color bgAlpha: root.bgAlpha
        readonly property color background: colorAdapter.background !== "" ? colorAdapter.background : "#000000"
        readonly property color surface: root.surface
        readonly property color surfaceAlt: colorAdapter.surfaceAlt !== "" ? colorAdapter.surfaceAlt : "#1F1F23"
        readonly property color surfaceHover: root.surfaceHover
        readonly property color border: root.border
        readonly property color fg: root.fg
        readonly property color foreground: root.fg
        readonly property color fgMuted: root.fgMuted
        readonly property color subtext: root.fgMuted
        readonly property color accent: root.accent
        readonly property color accentFg: root.accentFg
        readonly property color success: root.success
        readonly property color warning: root.warning
        readonly property color urgent: root.urgent
    }

    // Pure OLED outer surfaces & theme-reactive inner tokens
    readonly property color bg: "#000000"
    readonly property color bgAlpha: "#000000"
    readonly property bool hasSurfaceOverride: /^#[0-9A-Fa-f]{6}$/.test(Config.appearanceSurfaceOverride || "")
    readonly property bool hasFgOverride: /^#[0-9A-Fa-f]{6}$/.test(Config.appearanceFgOverride || "")
    readonly property bool hasUrgentOverride: /^#[0-9A-Fa-f]{6}$/.test(Config.appearanceUrgentOverride || "")
    readonly property bool hasSuccessOverride: /^#[0-9A-Fa-f]{6}$/.test(Config.appearanceSuccessOverride || "")
    readonly property bool hasWarningOverride: /^#[0-9A-Fa-f]{6}$/.test(Config.appearanceWarningOverride || "")
    readonly property bool hasBorderOverride: /^#[0-9A-Fa-f]{6}$/.test(Config.appearanceBorderOverride || "")
    readonly property color _baseSurface: hasSurfaceOverride
        ? Config.appearanceSurfaceOverride
        : (colorAdapter.surface !== "" ? colorAdapter.surface : "#141416")
    readonly property color _baseSurfaceHover: hasSurfaceOverride
        ? Qt.lighter(Config.appearanceSurfaceOverride, 1.32)
        : (colorAdapter.surfaceHover !== ""
            ? colorAdapter.surfaceHover
            : (colorAdapter.surfaceAlt !== "" ? colorAdapter.surfaceAlt : "#1F1F23"))
    readonly property color surface: {
        if (hasSurfaceOverride) return _baseSurface
        if (Config.appearanceSurfaceTone === "pure") return "#0A0A0C"
        if (Config.appearanceSurfaceTone === "elevated") return Qt.lighter(_baseSurface, 1.38)
        return _baseSurface
    }
    readonly property color surfaceHover: {
        if (hasSurfaceOverride) return _baseSurfaceHover
        if (Config.appearanceSurfaceTone === "pure") return "#141418"
        if (Config.appearanceSurfaceTone === "elevated") return Qt.lighter(_baseSurfaceHover, 1.24)
        return _baseSurfaceHover
    }
    readonly property color border: hasBorderOverride
        ? Config.appearanceBorderOverride
        : (colorAdapter.border !== "" ? colorAdapter.border : "#262626")
    readonly property color fg: hasFgOverride
        ? Config.appearanceFgOverride
        : (colorAdapter.fg !== ""
            ? colorAdapter.fg
            : (colorAdapter.foreground !== "" ? colorAdapter.foreground : "#EAE3D2"))
    readonly property color fgMuted: hasFgOverride
        ? Qt.darker(Config.appearanceFgOverride, 1.48)
        : (colorAdapter.fgMuted !== ""
            ? colorAdapter.fgMuted
            : (colorAdapter.subtext !== "" ? colorAdapter.subtext : "#9C968B"))
    readonly property color navButtonBg: Qt.darker(surface, 1.15)
    readonly property color cardNested: Qt.darker(surface, 1.12)
    readonly property color trackBg: Qt.darker(surface, 1.9)
    readonly property color weekdayMuted: Qt.rgba(fgMuted.r, fgMuted.g, fgMuted.b, 0.78)
    readonly property color dayOutOfMonth: Qt.rgba(fgMuted.r, fgMuted.g, fgMuted.b, 0.45)
    readonly property bool hasAccentOverride: /^#[0-9A-Fa-f]{6}$/.test(Config.appearanceAccentOverride || "")
    readonly property color accent: hasAccentOverride
        ? Config.appearanceAccentOverride
        : (colorAdapter.accent !== "" ? colorAdapter.accent : "#4FD1A5")
    readonly property color accentFg: {
        if (!hasAccentOverride && colorAdapter.accentFg !== "") {
            return colorAdapter.accentFg
        }
        const c = accent
        const lum = 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
        return lum > 0.42 ? "#000000" : "#FFFFFF"
    }
    readonly property color success: hasSuccessOverride
        ? Config.appearanceSuccessOverride
        : (colorAdapter.success !== "" ? colorAdapter.success : "#4FD1A5")
    readonly property color warning: hasWarningOverride
        ? Config.appearanceWarningOverride
        : (colorAdapter.warning !== "" ? colorAdapter.warning : "#D8B979")
    readonly property color urgent: hasUrgentOverride
        ? Config.appearanceUrgentOverride
        : (colorAdapter.urgent !== "" ? colorAdapter.urgent : "#D96B6B")

    // Typography & geometry tokens
    readonly property int fontSizeXs: Math.round(10 * fontScale)
    readonly property int fontSizeSm: Math.round(11 * fontScale)
    readonly property int fontSizeMd: Math.round(13 * fontScale)
    readonly property int fontSizeLg: Math.round(15 * fontScale)
    readonly property int fontSizeXl: Math.round(20 * fontScale)

    readonly property int radiusSm: Math.max(6, Math.round(Config.appearancePanelRadius * 0.5))
    readonly property int radiusMd: Math.max(8, Math.round(Config.appearancePanelRadius * 0.7))
    readonly property int radiusLg: Config.appearancePanelRadius
    readonly property int radiusXl: Config.expandedRadius

    // Motion durations respecting Config.reducedMotion
    readonly property int animFast: Config.reducedMotion ? 0 : 140
    readonly property int animNormal: Config.reducedMotion ? 0 : 240
    readonly property int animSlow: Config.reducedMotion ? 0 : 340

    function reloadPalette() {
        paletteFile.reload()
    }

    FileView {
        id: paletteFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/colors.json"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        JsonAdapter {
            id: colorAdapter
            // V1 palette keys
            property string background: "#000000"
            property string surface: "#141416"
            property string surfaceAlt: "#1F1F23"
            property string foreground: "#EAE3D2"
            property string subtext: "#9C968B"
            property string accent: "#4FD1A5"
            property string success: "#4FD1A5"
            property string warning: "#D8B979"
            property string urgent: "#D96B6B"
            property string border: "#262626"

            // Optional V2 palette keys (override V1 keys when provided)
            property string bg: ""
            property string bgAlpha: ""
            property string surfaceHover: ""
            property string fg: ""
            property string fgMuted: ""
            property string accentFg: ""
        }
    }
}
