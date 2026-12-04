import QtQuick
import qs.config

// Software-safe 3-arc Wi-Fi icon via Canvas (consistent across satellite & Control Center)
Canvas {
    id: root

    property int bars: 3
    property color activeColor: Theme.fg
    property color inactiveColor: Theme.border
    property color dotColor: Theme.fg

    width: 14
    height: 14
    antialiasing: true

    Component.onCompleted: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onBarsChanged: requestPaint()
    onActiveColorChanged: requestPaint()
    onInactiveColorChanged: requestPaint()
    onDotColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.clearRect(0, 0, width, height)

        const s = Math.min(width, height) / 14.0
        if (s <= 0) return

        const ox = width / 2
        const oy = height / 2 + 4.2 * s
        const start = -Math.PI * 0.75
        const end = -Math.PI * 0.25
        const radii = [3.4 * s, 6.1 * s, 8.8 * s]

        ctx.lineWidth = 1.5 * s
        ctx.lineCap = "round"

        for (let i = 0; i < radii.length; i++) {
            ctx.beginPath()
            ctx.arc(ox, oy, radii[i], start, end, false)
            ctx.strokeStyle = (root.bars >= i + 1) ? root.activeColor : root.inactiveColor
            ctx.stroke()
        }

        // Bottom dot
        ctx.beginPath()
        ctx.arc(ox, oy, 1.15 * s, 0, Math.PI * 2, false)
        ctx.fillStyle = root.dotColor
        ctx.fill()
    }
}
