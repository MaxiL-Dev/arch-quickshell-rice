import QtQuick
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services
import qs.modules.media

Item {
    id: root

    property int maxPopupWidth: 396
    property bool activeOnScreen: Core.ShellState.activeMode === "media"

    readonly property bool hasMedia: Services.MediaService.hasPlayer
    readonly property bool isPlaying: Services.MediaService.isPlaying
    readonly property string artUrl: Services.MediaService.artUrl

    readonly property bool isActive: activeOnScreen
    readonly property bool isHovered: Config.stageLiftOnHover && !isActive && satMouse.containsMouse
    readonly property bool shouldShow: !Config.gameMode && (Config.alwaysShowMediaPill || hasMedia || isActive)

    property real hoverOffsetX: isHovered ? -3 : 0

    visible: shouldShow
    implicitWidth: shouldShow ? (isActive ? maxPopupWidth : Config.collapsedHeight) : 0
    implicitHeight: isActive ? 184 : 49
    clip: false

    Behavior on implicitWidth {
        NumberAnimation {
            duration: root.isActive
                ? (Config.reducedMotion ? 120 : 420)
                : (Config.reducedMotion ? 100 : 360)
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: root.isActive
                ? (Config.reducedMotion ? 120 : 420)
                : (Config.reducedMotion ? 100 : 360)
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    onHasMediaChanged: artCanvas.syncArt()
    onArtUrlChanged: artCanvas.syncArt()

    Behavior on hoverOffsetX {
        NumberAnimation {
            duration: Config.reducedMotion ? 100 : 360
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    IslandSurface {
        id: surface
        readonly property int targetW: root.isActive ? root.maxPopupWidth : (root.isHovered ? 42 : Config.collapsedHeight)
        readonly property int targetH: root.isActive ? 184 : (root.isHovered ? 42 : Config.collapsedHeight)

        x: root.isActive ? 0 : ((parent.width - width) / 2 + root.hoverOffsetX)
        y: root.isActive ? 0 : (root.isHovered ? 5 : 0)
        width: root.isActive ? parent.width : targetW
        height: root.isActive ? parent.height : targetH
        swellMode: !root.isActive
        cornerRadius: root.isActive ? 26 : (targetH / 2)
        topFlat: Config.notchMode
        elevated: false
        border.width: 0
        border.color: "transparent"
        color: Theme.bgAlpha
        clip: true

        Behavior on width {
            NumberAnimation {
                duration: root.isActive
                    ? (Config.reducedMotion ? 120 : 420)
                    : (Config.reducedMotion ? 100 : 360)
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        Behavior on height {
            NumberAnimation {
                duration: root.isActive
                    ? (Config.reducedMotion ? 120 : 420)
                    : (Config.reducedMotion ? 100 : 360)
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        Behavior on y {
            NumberAnimation {
                duration: root.isActive
                    ? (Config.reducedMotion ? 120 : 420)
                    : (Config.reducedMotion ? 100 : 360)
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        Image {
            id: artProbe
            visible: false
            source: root.hasMedia ? root.artUrl : ""
            sourceSize: Qt.size(64, 64)
            asynchronous: true
            onStatusChanged: {
                if (status === Image.Ready) {
                    artCanvas.requestPaint()
                }
            }
        }

        Item {
            id: contentGroup
            anchors.centerIn: parent
            width: 18
            height: 18
            scale: root.isHovered ? 1.18 : 1.0
            opacity: root.isActive ? 0.0 : 1.0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: Config.reducedMotion ? 80 : 220
                    easing.type: Easing.OutCubic
                }
            }

            Behavior on scale {
                NumberAnimation {
                    duration: Config.reducedMotion ? 100 : 360
                    easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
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
                text: "󰎈"
                font.family: Theme.iconFontFamily
                font.pixelSize: 13
                color: root.hasMedia ? Theme.fg : Theme.fgMuted
            }
        }

        MediaPopup {
            id: mediaView
            anchors.fill: parent
            opacity: root.isActive ? 1.0 : 0.0
            visible: opacity > 0.01
            enabled: root.isActive

            Behavior on opacity {
                NumberAnimation {
                    duration: Config.reducedMotion ? 80 : 220
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Right-click anywhere inside the expanded media card closes back to idle
        TapHandler {
            enabled: root.isActive
            acceptedButtons: Qt.RightButton
            onTapped: Core.ShellState.collapse("left")
        }
    }

    // Fixed anti-flicker hover/click area anchored at y: 0 (disabled when expanded)
    MouseArea {
        id: satMouse
        x: (parent.width - width) / 2
        y: 0
        width: 44
        height: 49
        z: 10
        hoverEnabled: true
        visible: !root.isActive
        enabled: visible
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                Core.ShellState.collapse("left")
            } else {
                Core.ShellState.expand("left")
            }
        }
    }
}
