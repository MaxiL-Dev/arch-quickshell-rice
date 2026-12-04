import Quickshell
import Quickshell.Wayland
import QtQuick
import qs.services as Services

Scope {
    id: root

    readonly property string wallpaperPath: Services.ThemeWallpaperService.currentWallpaper
    readonly property bool active: Services.ThemeWallpaperService.fallbackWallpaperActive
        && wallpaperPath !== ""

    function fileUrl(path) {
        if (!path) return ""
        if (path.startsWith("file://")) return path
        return Qt.resolvedUrl("file://" + encodeURI(path).replace(/#/g, "%23").replace(/\?/g, "%3F"))
    }

    Variants {
        model: root.active ? Quickshell.screens : []

        PanelWindow {
            id: wallWin
            required property var modelData
            screen: modelData

            readonly property real dpr: Math.max(1, modelData.devicePixelRatio || 1)
            readonly property int targetWidth: Math.max(1, Math.round((modelData.width || 1280) * dpr))
            readonly property int targetHeight: Math.max(1, Math.round((modelData.height || 800) * dpr))

            WlrLayershell.layer: WlrLayer.Background
            WlrLayershell.namespace: "quickshell-wallpaper"
            WlrLayershell.exclusiveZone: -1
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }

            color: "#000000"

            Image {
                anchors.fill: parent
                source: root.fileUrl(root.wallpaperPath)
                // Bound decoded buffer to screen coverage size instead of decoding 4K+ originals
                sourceSize: Qt.size(
                    Math.max(wallWin.targetWidth, Math.round(wallWin.targetHeight * 1.85)),
                    Math.max(wallWin.targetHeight, Math.round(wallWin.targetWidth * 1.85))
                )
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                cache: false
            }
        }
    }
}
