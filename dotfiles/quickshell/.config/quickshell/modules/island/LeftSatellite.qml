import QtQuick
import Quickshell.Widgets
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    readonly property bool hasMedia: Services.MediaService.hasPlayer
    readonly property bool isPlaying: Services.MediaService.isPlaying
    readonly property string artUrl: Services.MediaService.artUrl

    readonly property bool isActive: Core.ShellState.activeMode === "media"
    readonly property bool shouldShow: !Config.gameMode && (Config.alwaysShowMediaPill || hasMedia || isActive)

    visible: width > 0
    implicitWidth: shouldShow ? Config.collapsedHeight : 0
    implicitHeight: Config.collapsedHeight
    clip: true

    Behavior on implicitWidth {
        enabled: !Config.reducedMotion
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    IslandSurface {
        id: surface
        anchors.fill: parent
        cornerRadius: height / 2
        topFlat: Config.notchMode
        elevated: root.isActive || (Config.stageLiftOnHover && satMouse.containsMouse)
        color: root.isActive ? Theme.accent : (satMouse.containsMouse ? Theme.surfaceHover : Theme.bgAlpha)

        // Album art when active media provides artUrl
        ClippingRectangle {
            anchors.centerIn: parent
            width: parent.width - 6
            height: parent.height - 6
            radius: width / 2
            visible: root.hasMedia && root.artUrl !== ""
            color: "transparent"

            Image {
                anchors.fill: parent
                source: root.artUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
        }

        // Default music glyph
        Text {
            anchors.centerIn: parent
            visible: !root.hasMedia || root.artUrl === ""
            text: root.isPlaying ? "󰐊" : "󰎈"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMd
            color: root.isActive ? Theme.accentFg : (root.hasMedia ? Theme.accent : Theme.fg)
        }

        // Playing pulse dot
        Rectangle {
            visible: root.isPlaying && !root.isActive
            width: 6
            height: 6
            radius: 3
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            anchors.margins: 3
            color: Theme.success
            border.width: 1
            border.color: Theme.bg
        }

        MouseArea {
            id: satMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Core.ShellState.toggle("media")
        }
    }
}
