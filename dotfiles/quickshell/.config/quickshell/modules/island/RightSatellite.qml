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
    readonly property bool shouldShow: !Config.gameMode

    visible: width > 0
    implicitWidth: shouldShow ? Config.collapsedHeight : 0
    implicitHeight: Config.collapsedHeight
    clip: true

    onIsLaptopChanged: ringCanvas.requestPaint()
    onBatteryPercentChanged: ringCanvas.requestPaint()
    onIsActiveChanged: ringCanvas.requestPaint()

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

        // Centered network status icon (Wi-Fi / Ethernet)
        Text {
            anchors.centerIn: parent
            text: Services.NetworkService.icon
            font.family: Theme.iconFontFamily
            font.pixelSize: 13
            color: Theme.fg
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
