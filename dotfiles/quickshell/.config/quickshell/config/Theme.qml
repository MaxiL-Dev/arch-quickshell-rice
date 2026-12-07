pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    id: root

    // Legacy compatibility tokens
    readonly property int barHeight: Config.collapsedHeight
    readonly property int radius: Config.cornerRadius
    readonly property int padding: Config.innerPadding
    readonly property string fontFamily: Qt.fontFamilies().indexOf("Inter") !== -1
        ? "Inter"
        : (Qt.fontFamilies().indexOf("Adwaita Sans") !== -1 ? "Adwaita Sans" : "Liberation Sans")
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
    readonly property color surface: colorAdapter.surface !== "" ? colorAdapter.surface : "#141416"
    readonly property color surfaceHover: colorAdapter.surfaceHover !== ""
        ? colorAdapter.surfaceHover
        : (colorAdapter.surfaceAlt !== "" ? colorAdapter.surfaceAlt : "#1F1F23")
    readonly property color border: colorAdapter.border !== "" ? colorAdapter.border : "#262626"
    readonly property color fg: colorAdapter.fg !== ""
        ? colorAdapter.fg
        : (colorAdapter.foreground !== "" ? colorAdapter.foreground : "#EAE3D2")
    readonly property color fgMuted: colorAdapter.fgMuted !== ""
        ? colorAdapter.fgMuted
        : (colorAdapter.subtext !== "" ? colorAdapter.subtext : "#9C968B")
    readonly property color navButtonBg: Qt.darker(surface, 1.15)
    readonly property color cardNested: Qt.darker(surface, 1.12)
    readonly property color trackBg: Qt.darker(surface, 1.9)
    readonly property color weekdayMuted: Qt.rgba(fgMuted.r, fgMuted.g, fgMuted.b, 0.78)
    readonly property color dayOutOfMonth: Qt.rgba(fgMuted.r, fgMuted.g, fgMuted.b, 0.45)
    readonly property color accent: colorAdapter.accent !== "" ? colorAdapter.accent : "#4FD1A5"
    readonly property color accentFg: colorAdapter.accentFg !== "" ? colorAdapter.accentFg : bg
    readonly property color success: colorAdapter.success !== "" ? colorAdapter.success : "#4FD1A5"
    readonly property color warning: colorAdapter.warning !== "" ? colorAdapter.warning : "#D8B979"
    readonly property color urgent: colorAdapter.urgent !== "" ? colorAdapter.urgent : "#D96B6B"

    // Typography & geometry tokens
    readonly property int fontSizeXs: 10
    readonly property int fontSizeSm: 11
    readonly property int fontSizeMd: 13
    readonly property int fontSizeLg: 15
    readonly property int fontSizeXl: 20

    readonly property int radiusSm: 10
    readonly property int radiusMd: 14
    readonly property int radiusLg: Config.cornerRadius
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
