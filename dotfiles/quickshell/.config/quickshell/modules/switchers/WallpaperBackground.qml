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
            required property var modelData
            screen: modelData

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
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                cache: true
            }
        }
    }
}
