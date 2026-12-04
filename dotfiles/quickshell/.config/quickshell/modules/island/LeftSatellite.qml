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
    readonly property bool hasValidArt: Services.MediaService.hasActivePlayer && artUrl !== ""
    readonly property bool vinylReady: hasValidArt && satVinylImg.status === Image.Ready

    readonly property bool isActive: activeOnScreen
    readonly property bool isHovered: Config.stageLiftOnHover && !isActive && !Config.gameMode && root.width <= 44 && satMouse.containsMouse
    readonly property bool shouldShow: Config.alwaysShowMediaPill || hasMedia || isActive

    property real hoverExpand: isHovered ? 8 : 0
    property real hoverDropY: isHovered ? 5 : 0
    property real hoverShiftX: isHovered ? -3 : 0

    visible: shouldShow
    implicitWidth: shouldShow ? (isActive ? maxPopupWidth : (Config.gameMode ? 26 : Config.collapsedHeight)) : 0
    implicitHeight: isActive ? 206 : (Config.gameMode ? 26 : Config.collapsedHeight)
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

        // Anchored to parent's right edge in normal mode (grows leftward), left-anchored in Game Mode bar
        anchors.right: parent.right
        anchors.rightMargin: -(root.hoverExpand / 2 + root.hoverShiftX)
        y: root.hoverDropY
        width: Math.max(Config.gameMode && !root.isActive ? 26 : Config.collapsedHeight, root.width + root.hoverExpand)
        height: Math.max(Config.gameMode && !root.isActive ? 26 : Config.collapsedHeight, root.height + root.hoverExpand)
        swellMode: !root.isActive
        cornerRadius: root.isActive ? 26 : Math.round(height / 2)
        topFlat: root.isActive ? false : (Config.notchMode || Config.gameMode)
        elevated: false
        border.width: 0
        border.color: "transparent"
        color: (Config.gameMode && !root.isActive) ? "transparent" : Theme.bgAlpha
        clip: true

        // Subtle circular hover indicator when integrated inside the 26px Game Mode bar
        Rectangle {
            anchors.centerIn: parent
            width: 22
            height: 22
            radius: 11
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
            width: Config.collapsedHeight
            height: Config.collapsedHeight
            scale: (Config.gameMode && !root.isActive) ? 0.72 : (root.isHovered ? 1.14 : 1.0)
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

            // 22x22 cover art rotating inside 34x34 OLED frame (diagonal ~31.1px < 34px)
            Image {
                id: satVinylImg
                anchors.centerIn: parent
                width: 22
                height: 22
                source: root.hasValidArt ? root.artUrl : ""
                sourceSize: Qt.size(44, 44)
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
                    running: root.hasValidArt && root.vinylReady && Core.ShellState.activeMode !== "media"
                    paused: running && !root.isPlaying
                }
            }

            // Static 34x34 OLED black ring mask cutting a crisp 22px circular window around the spinning cover
            Canvas {
                id: vinylMask
                anchors.fill: parent
                antialiasing: true
                visible: satVinylImg.visible
                opacity: satVinylImg.opacity

                Component.onCompleted: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onVisibleChanged: if (visible) requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)
                    if (width <= 0 || height <= 0) return

                    const cx = width / 2
                    const cy = height / 2
                    const outerR = Math.min(width, height) / 2
                    const innerR = 11
                    const ringThickness = Math.max(1, outerR - innerR)
                    const midR = innerR + ringThickness / 2

                    // Stroke ring from r=11..17 so inner 22px circle and outer 34px corners stay transparent
                    ctx.strokeStyle = "#000000"
                    ctx.lineWidth = ringThickness + 0.4
                    ctx.beginPath()
                    ctx.arc(cx, cy, midR, 0, Math.PI * 2)
                    ctx.stroke()
                }
            }

            // Center vinyl spindle hole dot
            Rectangle {
                anchors.centerIn: parent
                width: 5
                height: 5
                radius: 2.5
                color: "#000000"
                border.width: 1
                border.color: "#33FFFFFF"
                visible: satVinylImg.visible
                opacity: satVinylImg.opacity
            }

            // Discreet music glyph when idle, no cover art, or loading failed
            Text {
                anchors.centerIn: parent
                opacity: root.vinylReady ? 0.0 : 1.0
                visible: opacity > 0.01
                text: "󰎈"
                font.family: Theme.iconFontFamily
                font.pixelSize: 13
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
        width: Config.gameMode ? 34 : 44
        height: Config.gameMode ? 26 : 49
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
