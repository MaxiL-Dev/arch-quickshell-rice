import QtQuick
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

    onHasMediaChanged: artCanvas.syncArt()
    onArtUrlChanged: artCanvas.syncArt()

    Behavior on implicitWidth {
        enabled: !Config.reducedMotion
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    IslandSurface {
        id: surface
        anchors.fill: parent
        cornerRadius: height / 2
        topFlat: Config.notchMode
        elevated: false
        border.width: 0
        border.color: "transparent"
        color: (root.isActive || satMouse.containsMouse) ? Theme.surfaceHover : Theme.bgAlpha

        Image {
            id: artProbe
            visible: false
            source: root.hasMedia ? root.artUrl : ""
            asynchronous: true
            onStatusChanged: {
                if (status === Image.Ready) {
                    artCanvas.requestPaint()
                }
            }
        }

        // Software-safe rounded 18x18 album art via Canvas
        Canvas {
            id: artCanvas
            anchors.centerIn: parent
            width: 18
            height: 18
            antialiasing: true
            readonly property bool artReady: root.hasMedia && root.artUrl !== "" && isImageLoaded(root.artUrl)
            visible: artReady

            function syncArt() {
                if (!root.hasMedia || root.artUrl === "") {
                    requestPaint()
                    return
                }
                if (isImageLoaded(root.artUrl)) {
                    requestPaint()
                } else {
                    loadImage(root.artUrl)
                }
            }

            Component.onCompleted: syncArt()
            onImageLoaded: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d")
                ctx.clearRect(0, 0, width, height)
                if (!root.hasMedia || root.artUrl === "" || !isImageLoaded(root.artUrl)) {
                    return
                }
                const r = 4
                ctx.save()
                ctx.beginPath()
                ctx.moveTo(r, 0)
                ctx.lineTo(width - r, 0)
                ctx.arcTo(width, 0, width, r, r)
                ctx.lineTo(width, height - r)
                ctx.arcTo(width, height, width - r, height, r)
                ctx.lineTo(r, height)
                ctx.arcTo(0, height, 0, height - r, r)
                ctx.lineTo(0, r)
                ctx.arcTo(0, 0, r, 0, r)
                ctx.closePath()
                ctx.clip()

                if (artProbe.status === Image.Ready && artProbe.implicitWidth > 0 && artProbe.implicitHeight > 0) {
                    const iw = artProbe.implicitWidth
                    const ih = artProbe.implicitHeight
                    const side = Math.min(iw, ih)
                    const sx = (iw - side) / 2
                    const sy = (ih - side) / 2
                    ctx.drawImage(root.artUrl, sx, sy, side, side, 0, 0, width, height)
                } else {
                    ctx.drawImage(root.artUrl, 0, 0, width, height)
                }
                ctx.restore()
            }
        }

        // Discreet music glyph when idle or no cover art
        Text {
            anchors.centerIn: parent
            visible: !artCanvas.visible
            text: root.isPlaying ? "󰐊" : "󰎈"
            font.family: Theme.iconFontFamily
            font.pixelSize: 13
            color: root.hasMedia ? Theme.fg : Theme.fgMuted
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
