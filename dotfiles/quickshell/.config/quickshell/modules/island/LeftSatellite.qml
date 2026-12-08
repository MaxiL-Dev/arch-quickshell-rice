import QtQuick
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services
import qs.modules.media

Item {
    id: root

    readonly property real uiScale: Config.islandScale
    readonly property int effectiveHeight: Math.round(Config.islandHeight * uiScale)
    readonly property int gameBarH: Math.round(Config.gameModeBarHeight * uiScale)
    readonly property int satSize: (Config.gameMode && !isActive) ? gameBarH : effectiveHeight
    readonly property int visualDiam: {
        if (Config.gameMode && !isActive) {
            const raw = Math.max(12, Math.floor((gameBarH - 2) * Config.gameModeIconScale))
            return (raw % 2 !== gameBarH % 2) ? Math.max(12, raw - 1) : raw
        }
        return effectiveHeight
    }

    property int maxPopupWidth: Math.round(396 * uiScale)
    property int maxPopupHeight: Math.round(206 * uiScale)
    property bool activeOnScreen: Core.ShellState.activeMode === "media"

    readonly property bool hasMedia: Services.MediaService.hasPlayer
    readonly property bool isPlaying: Services.MediaService.isPlaying
    readonly property string artUrl: Services.MediaService.artUrl
    readonly property bool hasValidArt: Services.MediaService.hasActivePlayer && artUrl !== ""
    readonly property bool vinylReady: Config.showVinylCover && hasValidArt && satVinylImg.status === Image.Ready && vinylCanvas.artDrawn

    readonly property bool isActive: activeOnScreen
    readonly property bool isHovered: Config.motionIslandHover
        && !Config.effectiveReducedMotion
        && !isActive
        && root.shouldShow
        && satMouse.containsMouse
        && (Config.gameMode || root.width <= (effectiveHeight + Math.round(10 * uiScale)))
    readonly property bool shouldShow: Config.showLeftSatellite || isActive

    opacity: shouldShow ? 1.0 : 0.0
    visible: opacity > 0.01
    enabled: shouldShow
    implicitWidth: shouldShow ? (isActive ? maxPopupWidth : satSize) : 0
    implicitHeight: isActive ? maxPopupHeight : satSize
    clip: false

    Connections {
        target: Config
        function onShowLeftSatelliteChanged() {
            if (!Config.showLeftSatellite) {
                Core.ShellState.closeIf("media")
            }
        }
    }

    Behavior on opacity {
        NumberAnimation {
            duration: Config.reducedMotion ? 80 : 220
            easing.type: Easing.OutCubic
        }
    }

    Behavior on implicitWidth {
        NumberAnimation {
            duration: Config.animDuration(root.isActive ? 400 : 340)
            easing.type: Config.animEasingType()
            easing.overshoot: Config.animOvershoot()
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: Config.animDuration(root.isActive ? 400 : 340)
            easing.type: Config.animEasingType()
            easing.overshoot: Config.animOvershoot()
        }
    }

    IslandSurface {
        id: surface

        readonly property real collapsedR: root.satSize / 2.0
        readonly property real expandedR: Math.round(Config.islandExpandedRadius * root.uiScale)
        readonly property real morphT: Math.max(0.0, Math.min(1.0, (Math.min(width, height) - root.satSize) / Math.max(1.0, 12.0 * root.uiScale)))

        // Anchored to parent's right edge so morphing expands smoothly leftward
        anchors.right: parent.right
        y: (root.isHovered && !Config.notchMode && !Config.gameMode) ? Math.round(5 * root.uiScale) : 0
        width: root.width
        height: root.height
        swellMode: !root.isActive
        cornerRadius: collapsedR + (expandedR - collapsedR) * morphT
        topFlat: (Config.notchMode && !Config.gameMode) || (!root.isActive && Config.gameMode)
        elevated: false
        border.width: 0
        border.color: "transparent"
        color: (Config.gameMode && !root.isActive) ? "transparent" : Theme.bgAlpha
        clip: root.isActive || width > (root.effectiveHeight + Math.round(10 * root.uiScale))
        transformOrigin: (Config.gameMode && !root.isActive)
            ? Item.Center
            : (Config.notchMode ? Item.Top : Item.Center)
        scale: root.isHovered ? (Config.gameMode ? Math.min(1.08, Config.motionHoverScale) : Config.motionHoverScale) : 1.0

        Behavior on y {
            NumberAnimation {
                duration: Config.animDuration(180)
                easing.type: Config.animEasingType()
                easing.overshoot: Config.animOvershoot()
            }
        }

        Behavior on scale {
            NumberAnimation {
                duration: Config.animDuration(180)
                easing.type: Config.animEasingType()
                easing.overshoot: Config.animOvershoot()
            }
        }

        // Subtle circular hover indicator when integrated inside the Game Mode bar
        Rectangle {
            anchors.centerIn: parent
            width: Math.max(16, root.gameBarH - Math.round(4 * root.uiScale))
            height: width
            radius: width / 2.0
            antialiasing: true
            color: Theme.colors.surface
            opacity: (Config.gameMode && !root.isActive && satMouse.containsMouse) ? 1.0 : 0.0
            visible: opacity > 0.01

            Behavior on opacity {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: 160; easing.type: Easing.OutCubic }
            }
        }

        Item {
            id: contentGroup
            anchors.centerIn: parent
            width: root.visualDiam
            height: root.visualDiam
            opacity: root.isActive ? 0.0 : 1.0
            visible: opacity > 0.01

            Behavior on opacity {
                NumberAnimation {
                    duration: Config.reducedMotion ? 80 : 220
                    easing.type: Easing.OutCubic
                }
            }

            // Auxiliary hidden image loader for HTTP/HTTPS & local album art dimensions
            Image {
                id: satVinylImg
                visible: false
                source: (Config.showVinylCover && root.hasValidArt) ? root.artUrl : ""
                sourceSize: Qt.size(Math.max(128, Math.ceil(root.visualDiam * 4)), Math.max(128, Math.ceil(root.visualDiam * 4)))
                asynchronous: true
                cache: false
                onStatusChanged: {
                    if (status === Image.Ready) {
                        vinylCanvas.syncCover()
                    } else if (status === Image.Error || status === Image.Null) {
                        vinylCanvas.clearCover()
                    }
                }
                onSourceChanged: vinylCanvas.syncCover()
            }

            // Pre-rendered circular vinyl Canvas (~82% cover diameter, strictly centered spin axis)
            Canvas {
                id: vinylCanvas
                anchors.centerIn: parent
                width: root.visualDiam
                height: root.visualDiam
                transformOrigin: Item.Center
                antialiasing: true
                smooth: true
                opacity: root.vinylReady ? 1.0 : 0.0
                visible: opacity > 0.01

                readonly property int satDim: root.visualDiam
                property bool artDrawn: false
                property string _loadedArtUrl: ""

                function clearCover() {
                    if (_loadedArtUrl !== "") {
                        unloadImage(_loadedArtUrl)
                        _loadedArtUrl = ""
                    }
                    artDrawn = false
                    requestPaint()
                }

                function syncCover() {
                    const targetUrl = (Config.showVinylCover && root.hasValidArt) ? root.artUrl : ""
                    if (_loadedArtUrl !== "" && _loadedArtUrl !== targetUrl) {
                        unloadImage(_loadedArtUrl)
                        _loadedArtUrl = ""
                    }
                    if (targetUrl === "") {
                        artDrawn = false
                        requestPaint()
                        return
                    }
                    if (isImageLoaded(targetUrl)) {
                        _loadedArtUrl = targetUrl
                        requestPaint()
                    } else {
                        artDrawn = false
                        _loadedArtUrl = targetUrl
                        loadImage(targetUrl)
                    }
                }

                Component.onCompleted: syncCover()
                Component.onDestruction: {
                    if (_loadedArtUrl !== "") {
                        unloadImage(_loadedArtUrl)
                        _loadedArtUrl = ""
                    }
                }
                onImageLoaded: requestPaint()
                onSatDimChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onVisibleChanged: if (visible && !artDrawn) syncCover()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    const targetUrl = (Config.showVinylCover && root.hasValidArt) ? root.artUrl : ""
                    if (targetUrl === "" || satVinylImg.status !== Image.Ready || !isImageLoaded(targetUrl) || satDim <= 0) {
                        artDrawn = false
                        return
                    }

                    const cx = width / 2.0
                    const cy = height / 2.0
                    const coverRadius = (satDim * 0.82) / 2.0
                    const coverDia = coverRadius * 2.0
                    if (coverRadius <= 1) {
                        artDrawn = false
                        return
                    }

                    const iw = satVinylImg.implicitWidth || satVinylImg.sourceSize.width
                    const ih = satVinylImg.implicitHeight || satVinylImg.sourceSize.height
                    if (iw <= 0 || ih <= 0) {
                        artDrawn = false
                        return
                    }

                    const scale = Math.max(coverDia / iw, coverDia / ih)
                    const dw = iw * scale
                    const dh = ih * scale
                    const dx = cx - dw / 2.0
                    const dy = cy - dh / 2.0

                    ctx.save()
                    ctx.beginPath()
                    ctx.arc(cx, cy, coverRadius, 0, Math.PI * 2, false)
                    ctx.clip()
                    ctx.drawImage(targetUrl, dx, dy, dw, dh)
                    ctx.restore()

                    // Smooth anti-aliased vinyl rim over the ctx.clip() edge
                    ctx.beginPath()
                    ctx.arc(cx, cy, coverRadius, 0, Math.PI * 2, false)
                    ctx.lineWidth = 1.6
                    ctx.strokeStyle = "#000000"
                    ctx.stroke()

                    // Discrete center vinyl spindle hole
                    const holeR = Math.max(2.5, satDim * 0.11)
                    ctx.beginPath()
                    ctx.arc(cx, cy, holeR, 0, Math.PI * 2, false)
                    ctx.fillStyle = "#000000"
                    ctx.fill()

                    artDrawn = true
                }

                Behavior on opacity {
                    NumberAnimation {
                        duration: Config.reducedMotion ? 80 : 220
                        easing.type: Easing.OutCubic
                    }
                }

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: Config.motionVinylDurationSec * 1000
                    loops: Animation.Infinite
                    easing.type: Easing.Linear
                    running: root.isPlaying && Config.showVinylCover && Config.motionVinylSpin && !Config.effectiveReducedMotion && root.hasValidArt && root.vinylReady && Core.ShellState.activeMode !== "media"
                }
            }

            // Discreet music glyph when idle, vinyl disabled, no cover art, or loading failed
            Text {
                anchors.centerIn: parent
                opacity: root.vinylReady ? 0.0 : 1.0
                visible: opacity > 0.01
                text: "󰎈"
                font.family: Theme.iconFontFamily
                font.italic: false
                font.pixelSize: Math.max(10, Math.round(root.visualDiam * 0.38))
                color: root.hasMedia ? Theme.fg : Theme.fgMuted

                Behavior on opacity {
                    NumberAnimation {
                        duration: Config.reducedMotion ? 80 : 220
                        easing.type: Easing.OutCubic
                    }
                }
            }
        }

        MediaPopup {
            id: mediaView
            anchors.centerIn: parent
            width: Math.round(parent.width / root.uiScale)
            height: Math.round(parent.height / root.uiScale)
            scale: root.uiScale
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

    // Fixed anti-flicker hover/click area anchored at y: 0 (disabled when hidden or expanded)
    MouseArea {
        id: satMouse
        x: (parent.width - width) / 2
        y: 0
        width: Config.gameMode ? Math.max(24, root.gameBarH + 6) : Math.max(44, root.effectiveHeight + Math.round(10 * root.uiScale))
        height: Config.gameMode ? root.gameBarH : Math.max(49, root.effectiveHeight + (Config.notchMode ? Math.round(10 * root.uiScale) : Math.round(15 * root.uiScale)))
        z: 10
        hoverEnabled: true
        visible: !root.isActive && root.shouldShow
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
