import QtQuick
import Quickshell.Hyprland
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services
import qs.modules.controlcenter

Item {
    id: root

    signal lockRequested()

    property int maxPopupWidth: 392
    property bool activeOnScreen: Core.ShellState.activeMode === "controlCenter"

    readonly property bool isActive: activeOnScreen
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

    property var visibleWorkspaces: []
    property string _wsSignature: ""
    property real hoverOffsetX: isHovered ? 3 : 0

    visible: shouldShow
    implicitWidth: shouldShow ? (isActive ? maxPopupWidth : Config.collapsedHeight) : 0
    implicitHeight: isActive ? 494 : 49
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

    function syncWorkspaces() {
        const wsList = Hyprland.workspaces ? Hyprland.workspaces.values : []
        const tlList = Hyprland.toplevels ? Hyprland.toplevels.values : []

        let focusedId = Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 0
        const occupied = {}

        for (let i = 0; i < tlList.length; i++) {
            const tl = tlList[i]
            if (tl && tl.workspace && tl.workspace.id > 0) {
                occupied[tl.workspace.id] = true
            }
        }

        for (let i = 0; i < wsList.length; i++) {
            const ws = wsList[i]
            if (!ws || ws.id <= 0) continue

            if (ws.focused && focusedId <= 0) {
                focusedId = ws.id
            }

            const hasToplevels = ws.toplevels && ws.toplevels.values && ws.toplevels.values.length > 0
            const hasIpcWindows = ws.lastIpcObject && (ws.lastIpcObject.windows || 0) > 0
            if (hasToplevels || hasIpcWindows) {
                occupied[ws.id] = true
            }
        }

        const ids = []
        for (const key in occupied) {
            const id = parseInt(key)
            if (!isNaN(id) && id > 0) {
                ids.push(id)
            }
        }

        if (focusedId > 0 && ids.indexOf(focusedId) === -1) {
            ids.push(focusedId)
        }

        ids.sort((a, b) => a - b)

        let selected = []
        if (ids.length === 0) {
            selected = [{ id: 1, focused: true }]
        } else {
            let sliced = ids
            if (ids.length > 5) {
                const focusIdx = ids.indexOf(focusedId)
                const start = focusIdx >= 0
                    ? Math.max(0, Math.min(ids.length - 5, focusIdx - 2))
                    : 0
                sliced = ids.slice(start, start + 5)
            }
            for (let i = 0; i < sliced.length; i++) {
                selected.push({
                    id: sliced[i],
                    focused: sliced[i] === focusedId
                })
            }
        }

        const sig = selected.map(w => w.id + (w.focused ? "*" : "")).join(",")
        if (sig !== root._wsSignature) {
            root._wsSignature = sig
            root.visibleWorkspaces = selected
            ringCanvas.requestPaint()
        }
    }

    Component.onCompleted: syncWorkspaces()

    onIsLaptopChanged: ringCanvas.requestPaint()
    onBatteryPercentChanged: ringCanvas.requestPaint()
    onWifiBarsChanged: wifiCanvas.requestPaint()

    Connections {
        target: Hyprland
        function onFocusedWorkspaceChanged() {
            root.syncWorkspaces()
        }
        function onRawEvent(event) {
            if (!event) return
            const n = event.name
            if (n === "workspace" || n === "workspacev2"
                    || n === "focusedmon" || n === "focusedmonv2"
                    || n === "openwindow" || n === "closewindow"
                    || n === "movewindow" || n === "movewindowv2"
                    || n === "createworkspace" || n === "createworkspacev2"
                    || n === "destroyworkspace" || n === "destroyworkspacev2") {
                Qt.callLater(root.syncWorkspaces)
            }
        }
    }

    Connections {
        target: Hyprland.workspaces
        function onValuesChanged() {
            root.syncWorkspaces()
        }
    }

    Connections {
        target: Hyprland.toplevels
        function onValuesChanged() {
            root.syncWorkspaces()
        }
    }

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
        readonly property int targetH: root.isActive ? 494 : (root.isHovered ? 42 : Config.collapsedHeight)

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

        // Fixed-size group scaled smoothly without triggering Canvas repaints on hover
        Item {
            id: contentGroup
            anchors.centerIn: parent
            width: 34
            height: 34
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

            // Split inner ring: top 152° battery arc + bottom 152° proportional Hyprland workspaces
            Canvas {
                id: ringCanvas
                anchors.centerIn: parent
                width: 34
                height: 34
                antialiasing: true

                Component.onCompleted: requestPaint()

                function degToRad(deg) {
                    return deg * Math.PI / 180.0
                }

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

                    // Top half (194° -> 346° clockwise = 152°): battery
                    const topStart = degToRad(194)
                    const topEnd = degToRad(346)
                    const topSpan = 152

                    if (root.isLaptop) {
                        ctx.beginPath()
                        ctx.arc(cx, cy, radius, topStart, topEnd, false)
                        ctx.strokeStyle = Theme.border
                        ctx.stroke()

                        const ratio = Math.max(0.0, Math.min(1.0, root.batteryPercent / 100.0))
                        if (ratio > 0) {
                            const chargeEnd = degToRad(194 + topSpan * ratio)
                            ctx.beginPath()
                            ctx.arc(cx, cy, radius, topStart, chargeEnd, false)
                            ctx.strokeStyle = Theme.colors.fg !== "" ? Theme.colors.fg : Theme.fg
                            ctx.stroke()
                        }
                    } else {
                        ctx.beginPath()
                        ctx.arc(cx, cy, radius, topStart, topEnd, false)
                        ctx.strokeStyle = Theme.colors.fg !== "" ? Theme.colors.fg : Theme.fg
                        ctx.stroke()
                    }

                    // Bottom half (166° -> 14° counter-clockwise = 152°): active/focused workspaces
                    const workspaces = root.visibleWorkspaces || []
                    const n = workspaces.length
                    if (n > 0) {
                        const span = 152.0
                        const gap = 16.0
                        const segAngle = (span - gap * (n - 1)) / n

                        for (let i = 0; i < n; i++) {
                            const startDeg = 166.0 - i * (segAngle + gap)
                            const endDeg = startDeg - segAngle
                            const isFocused = !!workspaces[i].focused

                            ctx.beginPath()
                            ctx.arc(cx, cy, radius, degToRad(startDeg), degToRad(endDeg), true)
                            ctx.strokeStyle = isFocused ? Theme.colors.accent : Theme.fg
                            ctx.stroke()
                        }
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

        ControlCenterPopup {
            id: controlCenterView
            anchors.fill: parent
            opacity: root.isActive ? 1.0 : 0.0
            visible: opacity > 0.01
            enabled: root.isActive
            onLockRequested: root.lockRequested()

            Behavior on opacity {
                NumberAnimation {
                    duration: Config.reducedMotion ? 80 : 220
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Right-click anywhere inside the expanded Control Center reduces/closes
        TapHandler {
            enabled: root.isActive
            acceptedButtons: Qt.RightButton
            onTapped: Core.ShellState.collapse("right")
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
                Core.ShellState.collapse("right")
            } else {
                Core.ShellState.expand("right")
            }
        }
    }
}
