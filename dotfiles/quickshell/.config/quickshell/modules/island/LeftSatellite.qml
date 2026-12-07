import QtQuick
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services
import qs.modules.media

Item {
    id: root

    readonly property real uiScale: Config.islandScale
    readonly property int satDiameter: Math.round(Config.islandHeight * uiScale)
    readonly property int gameBarH: Math.round(Config.gameModeBarHeight * uiScale)
    readonly property int activeSatDiameter: (Config.gameMode && !isActive) ? gameBarH : satDiameter
    readonly property int vinylSize: Math.max(8, Math.floor(satDiameter * 0.64))

    property int maxPopupWidth: Math.round(396 * uiScale)
    property int maxPopupHeight: Math.round(206 * uiScale)
    property bool activeOnScreen: Core.ShellState.activeMode === "media"

    readonly property bool hasMedia: Services.MediaService.hasPlayer
    readonly property bool isPlaying: Services.MediaService.isPlaying
    readonly property string artUrl: Services.MediaService.artUrl
    readonly property bool hasValidArt: Services.MediaService.hasActivePlayer && artUrl !== ""
    readonly property bool vinylReady: Config.showVinylCover && hasValidArt && satVinylImg.status === Image.Ready

    readonly property bool isActive: activeOnScreen
    readonly property bool isHovered: Config.stageLiftOnHover
        && !isActive
        && !Config.gameMode
        && root.shouldShow
        && root.width <= (satDiameter + Math.round(10 * uiScale))
        && satMouse.containsMouse
    readonly property bool shouldShow: Config.showLeftSatellite || isActive

    property real hoverExpand: isHovered ? Math.round(8 * uiScale) : 0
    property real hoverDropY: (isHovered && !Config.notchMode) ? Math.round(5 * uiScale) : 0
    property real hoverShiftX: isHovered ? -Math.round(3 * uiScale) : 0

    opacity: shouldShow ? 1.0 : 0.0
    visible: opacity > 0.01
    enabled: shouldShow
    implicitWidth: shouldShow ? (isActive ? maxPopupWidth : activeSatDiameter) : 0
    implicitHeight: isActive ? maxPopupHeight : activeSatDiameter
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

    Behavior on hoverExpand {
        NumberAnimation {
            duration: Config.reducedMotion ? 100 : 360
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    Behavior on hoverDropY {
        NumberAnimation {
            duration: Config.reducedMotion ? 100 : 360
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    Behavior on hoverShiftX {
        NumberAnimation {
            duration: Config.reducedMotion ? 100 : 360
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    IslandSurface {
        id: surface

        readonly property int effectiveCollapsedRadius: Math.min(Math.round(Config.islandCollapsedRadius * root.uiScale), Math.round(height / 2))
        readonly property int collapsedRadius: Config.islandCollapsedRadius >= Math.floor(Config.islandHeight / 2)
            ? Math.round(height / 2)
            : Math.min(Math.round(height / 2), effectiveCollapsedRadius + (root.isHovered ? Math.round(3 * root.uiScale) : 0))

        // Anchored to parent's right edge so morphing expands smoothly leftward
        anchors.right: parent.right
        anchors.rightMargin: -(root.hoverExpand / 2 + root.hoverShiftX)
        y: root.isActive ? 0 : root.hoverDropY
        width: Math.max(root.activeSatDiameter, root.width + root.hoverExpand)
        height: Math.max(root.activeSatDiameter, root.height + root.hoverExpand)
        swellMode: !root.isActive
        cornerRadius: root.isActive ? Math.round(Config.islandExpandedRadius * root.uiScale) : collapsedRadius
        topFlat: (Config.notchMode && !Config.gameMode) || (!root.isActive && Config.gameMode)
        elevated: false
        border.width: 0
        border.color: "transparent"
        color: (Config.gameMode && !root.isActive) ? "transparent" : Theme.bgAlpha
        clip: true

        // Subtle circular hover indicator when integrated inside the Game Mode bar
        Rectangle {
            anchors.centerIn: parent
            width: Math.max(18, root.gameBarH - Math.round(4 * root.uiScale))
            height: width
            radius: width / 2
            color: Theme.colors.surface
            opacity: (Config.gameMode && !root.isActive && satMouse.containsMouse) ? 1.0 : 0.0
            visible: opacity > 0.01

            Behavior on opacity {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }
        }

        Item {
            id: contentGroup
            anchors.centerIn: parent
            width: root.satDiameter
            height: root.satDiameter
            scale: (Config.gameMode && !root.isActive)
                ? ((root.gameBarH / Math.max(1, root.satDiameter)) * Config.gameModeIconScale)
                : (root.isHovered ? 1.14 : 1.0)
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
                    duration: Config.gameMode
                        ? (Config.reducedMotion ? 120 : 420)
                        : (Config.reducedMotion ? 100 : 360)
                    easing.type: Config.gameMode
                        ? Easing.OutQuint
                        : (Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline)
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                }
            }

            // Proportional spinning vinyl cover art (diagonal ~0.905 * satDiameter < satDiameter)
            Image {
                id: satVinylImg
                anchors.centerIn: parent
                width: root.vinylSize
                height: root.vinylSize
                source: (Config.showVinylCover && root.hasValidArt) ? root.artUrl : ""
                sourceSize: Qt.size(Math.max(44, root.vinylSize * 2), Math.max(44, root.vinylSize * 2))
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                smooth: true
                cache: false
                opacity: root.vinylReady ? 1.0 : 0.0
                visible: opacity > 0.01

                Behavior on opacity {
                    NumberAnimation {
                        duration: Config.reducedMotion ? 80 : 220
                        easing.type: Easing.OutCubic
                    }
                }

                RotationAnimation on rotation {
                    from: 0
                    to: 360
                    duration: 13000
                    loops: Animation.Infinite
                    easing.type: Easing.Linear
                    running: Config.showVinylCover && root.hasValidArt && root.vinylReady && Core.ShellState.activeMode !== "media"
                    paused: running && !root.isPlaying
                }
            }

            // Dynamic evenodd OLED black mask cutting a clean circular vinyl window at any satellite size
            Canvas {
                id: vinylMask
                anchors.fill: parent
                antialiasing: true
                visible: satVinylImg.visible
                opacity: satVinylImg.opacity

                readonly property int cutSize: root.vinylSize

                Component.onCompleted: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onCutSizeChanged: requestPaint()
                onVisibleChanged: if (visible) requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    if (width <= 0 || height <= 0) return

                    const cx = width / 2
                    const cy = height / 2
                    const holeR = Math.max(4, Math.min(Math.min(width, height) / 2 - 1, cutSize / 2))

                    ctx.beginPath()
                    ctx.rect(0, 0, width, height)
                    ctx.moveTo(cx + holeR, cy)
                    ctx.arc(cx, cy, holeR, 0, Math.PI * 2, true)
                    ctx.fillStyle = "#000000"
                    ctx.fill("evenodd")
                }
            }

            // Center vinyl spindle hole dot
            Rectangle {
                anchors.centerIn: parent
                width: Math.max(4, Math.round(root.vinylSize * 0.22))
                height: width
                radius: width / 2
                color: "#000000"
                border.width: 1
                border.color: "#33FFFFFF"
                visible: satVinylImg.visible
                opacity: satVinylImg.opacity
            }

            // Discreet music glyph when idle, vinyl disabled, no cover art, or loading failed
            Text {
                anchors.centerIn: parent
                opacity: root.vinylReady ? 0.0 : 1.0
                visible: opacity > 0.01
                text: "󰎈"
                font.family: Theme.iconFontFamily
                font.italic: false
                font.pixelSize: Math.max(10, Math.round(root.satDiameter * 0.38))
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
        width: Config.gameMode ? Math.max(24, root.gameBarH + 6) : Math.max(44, root.satDiameter + Math.round(10 * root.uiScale))
        height: Config.gameMode ? root.gameBarH : Math.max(49, root.satDiameter + (Config.notchMode ? Math.round(10 * root.uiScale) : Math.round(15 * root.uiScale)))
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
