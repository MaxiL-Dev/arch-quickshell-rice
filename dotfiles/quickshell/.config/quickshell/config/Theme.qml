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
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property alias colors: colorAdapter

    // V2 semantic color tokens (with safe fallbacks for V1 colors.json)
    readonly property color bg: colorAdapter.bg !== "" ? colorAdapter.bg : colorAdapter.background
    readonly property color bgAlpha: colorAdapter.bgAlpha !== ""
        ? colorAdapter.bgAlpha
        : Qt.rgba(bg.r, bg.g, bg.b, 0.92)
    readonly property color surface: colorAdapter.surface
    readonly property color surfaceHover: colorAdapter.surfaceHover !== ""
        ? colorAdapter.surfaceHover
        : colorAdapter.surfaceAlt
    readonly property color border: colorAdapter.border
    readonly property color fg: colorAdapter.fg !== "" ? colorAdapter.fg : colorAdapter.foreground
    readonly property color fgMuted: colorAdapter.fgMuted !== ""
        ? colorAdapter.fgMuted
        : colorAdapter.subtext
    readonly property color accent: colorAdapter.accent
    readonly property color accentFg: colorAdapter.accentFg !== ""
        ? colorAdapter.accentFg
        : bg
    readonly property color success: colorAdapter.success
    readonly property color warning: colorAdapter.warning
    readonly property color urgent: colorAdapter.urgent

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
            property string background: "#1e1e2e"
            property string surface: "#313244"
            property string surfaceAlt: "#45475a"
            property string foreground: "#cdd6f4"
            property string subtext: "#a6adc8"
            property string accent: "#89b4fa"
            property string success: "#a6e3a1"
            property string warning: "#f9e2af"
            property string urgent: "#f38ba8"
            property string border: "#585b70"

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
