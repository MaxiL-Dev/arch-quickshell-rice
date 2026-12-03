pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

Singleton {
    readonly property int barHeight: 34
    readonly property int radius: 8
    readonly property int padding: 12
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property alias colors: colorAdapter

    function reloadPalette() {
        paletteFile.reload()
    }

    FileView {
        id: paletteFile
        path: Quickshell.env("HOME") + "/.cache/quickshell/colors.json"
        watchChanges: true
        onFileChanged: reload()

        JsonAdapter {
            id: colorAdapter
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
        }
    }
}
