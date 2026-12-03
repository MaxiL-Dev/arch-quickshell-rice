import QtQuick
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    readonly property bool isActive: Core.ShellState.activeMode === "controlCenter"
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

    visible: width > 0
    implicitWidth: shouldShow ? Config.collapsedHeight : 0
    implicitHeight: Config.collapsedHeight
    clip: true

    onIsLaptopChanged: ringCanvas.requestPaint()
    onBatteryPercentChanged: ringCanvas.requestPaint()
    onIsActiveChanged: ringCanvas.requestPaint()
    onWifiBarsChanged: wifiCanvas.requestPaint()

    Behavior on implicitWidth {
        enabled: !Config.reducedMotion
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    IslandSurface {
        anchors.fill: parent
        cornerRadius: height / 2
        topFlat: Config.notchMode
        elevated: false
        border.width: 0
        border.color: "transparent"
        color: (root.isActive || satMouse.containsMouse) ? Theme.surfaceHover : Theme.bgAlpha

        // Inner circular ring (2px stroke, inset 3px from outer circle edge)
        Canvas {
            id: ringCanvas
            anchors.fill: parent
            antialiasing: true

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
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

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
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

        MouseArea {
            id: satMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Core.ShellState.toggle("controlCenter")
        }
    }
}
