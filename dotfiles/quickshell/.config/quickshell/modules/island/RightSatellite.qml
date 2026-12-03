import QtQuick
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    readonly property bool isActive: Core.ShellState.activeMode === "controlCenter"
    readonly property bool isHovered: Config.stageLiftOnHover && !isActive && satMouse.containsMouse
    readonly property bool isLaptop: Services.SystemInfo.isLaptop
    readonly property int batteryPercent: Services.SystemInfo.batteryPercent
    readonly property bool netConnected: Services.NetworkService.connected
    readonly property bool netWired: Services.NetworkService.isWired
    readonly property int netSignal: Services.NetworkService.signalStrength
    readonly property int wifiBars: {
        if (!netConnected) return -1
        if (netWired) return 3
        if (netSignal >= 70) return 3
        if (netSignal >= 40) return 2
        if (netSignal >= 15) return 1
        return 0
    }
    readonly property bool shouldShow: !Config.gameMode

    property real hoverOffsetX: isHovered ? 3 : 0

    visible: shouldShow
    implicitWidth: shouldShow ? Config.collapsedHeight : 0
    implicitHeight: 49
    clip: false

    onIsLaptopChanged: ringCanvas.requestPaint()
    onBatteryPercentChanged: ringCanvas.requestPaint()
    onIsActiveChanged: ringCanvas.requestPaint()
    onWifiBarsChanged: wifiCanvas.requestPaint()

    Behavior on hoverOffsetX {
        NumberAnimation {
            duration: Config.reducedMotion ? 100 : 360
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    IslandSurface {
        id: surface
        readonly property int targetSize: root.isHovered ? 42 : Config.collapsedHeight

        x: (parent.width - width) / 2 + root.hoverOffsetX
        y: root.isHovered ? 5 : 0
        width: targetSize
        height: targetSize
        swellMode: true
        cornerRadius: targetSize / 2
        topFlat: Config.notchMode
        elevated: false
        border.width: 0
        border.color: "transparent"
        color: Theme.bgAlpha

        Behavior on width {
            NumberAnimation {
                duration: Config.reducedMotion ? 100 : 360
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        Behavior on height {
            NumberAnimation {
                duration: Config.reducedMotion ? 100 : 360
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        Behavior on y {
            NumberAnimation {
                duration: Config.reducedMotion ? 100 : 360
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        // Fixed-size group scaled smoothly without triggering Canvas repaints on hover
        Item {
            id: contentGroup
            anchors.centerIn: parent
            width: 34
            height: 34
            scale: root.isHovered ? 1.18 : 1.0

            Behavior on scale {
                NumberAnimation {
                    duration: Config.reducedMotion ? 100 : 360
                    easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                }
            }

            // Inner circular ring (2px stroke, inset 3px from outer circle edge)
            Canvas {
                id: ringCanvas
                anchors.centerIn: parent
                width: 34
                height: 34
                antialiasing: true

                Component.onCompleted: requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    const lw = 2
                    const cx = width / 2
                    const cy = height / 2
                    const radius = Math.min(width, height) / 2 - 3 - lw / 2
                    if (radius <= 0) return

                    ctx.lineWidth = lw
                    ctx.lineCap = "round"

                    if (root.isLaptop) {
                        // Subtle background track for battery arc
                        ctx.beginPath()
                        ctx.arc(cx, cy, radius, 0, Math.PI * 2, false)
                        ctx.strokeStyle = Theme.border
                        ctx.stroke()

                        const ratio = Math.max(0.0, Math.min(1.0, root.batteryPercent / 100.0))
                        if (ratio > 0) {
                            const start = -Math.PI / 2
                            const end = start + Math.PI * 2 * ratio
                            ctx.beginPath()
                            ctx.arc(cx, cy, radius, start, end, false)
                            ctx.strokeStyle = Theme.fg
                            ctx.stroke()
                        }
                    } else {
                        // Full 100% ring on desktop / VM
                        ctx.beginPath()
                        ctx.arc(cx, cy, radius, 0, Math.PI * 2, false)
                        ctx.strokeStyle = Theme.fg
                        ctx.stroke()
                    }
                }
            }

            // Centered 3-arc Wi-Fi icon reflecting signal strength (software-safe Canvas)
            Canvas {
                id: wifiCanvas
                anchors.centerIn: parent
                width: 14
                height: 14
                antialiasing: true

                Component.onCompleted: requestPaint()

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    const ox = width / 2
                    const oy = 11.2
                    const start = -Math.PI * 0.75
                    const end = -Math.PI * 0.25
                    const radii = [3.4, 6.1, 8.8]

                    ctx.lineWidth = 1.5
                    ctx.lineCap = "round"

                    for (let i = 0; i < radii.length; i++) {
                        ctx.beginPath()
                        ctx.arc(ox, oy, radii[i], start, end, false)
                        ctx.strokeStyle = (root.wifiBars >= i + 1) ? Theme.fg : Theme.border
                        ctx.stroke()
                    }

                    // Bottom dot
                    ctx.beginPath()
                    ctx.arc(ox, oy, 1.15, 0, Math.PI * 2, false)
                    ctx.fillStyle = (root.wifiBars >= 0) ? Theme.fg : Theme.fgMuted
                    ctx.fill()
                }
            }
        }
    }

    // Fixed anti-flicker hover/click area anchored at y: 0
    MouseArea {
        id: satMouse
        x: (parent.width - width) / 2
        y: 0
        width: 44
        height: 49
        z: 10
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                Core.ShellState.collapse("right")
            } else {
                Core.ShellState.expand("right")
            }
        }
    }
}
