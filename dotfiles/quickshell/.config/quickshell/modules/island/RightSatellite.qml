import QtQuick
import Quickshell.Hyprland
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services
import qs.modules.controlcenter

FocusScope {
    id: root

    signal lockRequested()

    readonly property real uiScale: Config.islandScale
    readonly property int effectiveHeight: Math.round(Config.islandHeight * uiScale)
    readonly property int gameBarH: Math.round(Config.gameModeBarHeight * uiScale)
    readonly property int satSize: (Config.gameMode && !isActive) ? gameBarH : effectiveHeight
    readonly property int visualDiam: (Config.gameMode && !isActive)
        ? Math.max(14, Math.floor((gameBarH - 2) * Config.gameModeIconScale))
        : effectiveHeight

    property int screenWidth: 1280
    property int screenHeight: 900
    property real availableRightClusterWidth: 900
    property real selfY: 0
    property int maxPopupWidth: Math.round(Config.ccWidth * uiScale)
    property int maxPopupHeight: desiredPopupHeight
    readonly property int desiredPopupHeight: controlCenterView.desiredHeight
    property bool activeOnScreen: Core.ShellState.activeMode === "controlCenter"

    readonly property int cardGap: Math.round(Config.islandSatelliteGap * uiScale)
    readonly property bool subCardOpen: isActive && Core.ShellState.controlCenterSubmenu !== ""
    readonly property int subCardWidth: maxPopupWidth
    readonly property bool subFitsRight: (maxPopupWidth + cardGap + subCardWidth) <= availableRightClusterWidth
    readonly property int subAvailBottomH: Math.max(180, screenHeight - (selfY + maxPopupHeight + cardGap + 16))
    readonly property int subAvailRightH: Math.max(240, screenHeight - (selfY + 16))
    readonly property bool subUseBottom: {
        if (Config.ccSubmenuPlacement === "bottom") {
            return subAvailBottomH >= 180 || !subFitsRight
        }
        return !subFitsRight
    }
    readonly property string effectiveSubPlacement: subUseBottom ? "bottom" : "right"
    readonly property int subCardHeight: subUseBottom
        ? Math.min(subAvailBottomH, Math.round(400 * uiScale))
        : Math.min(subAvailRightH, Math.max(maxPopupHeight, Math.round(460 * uiScale)))

    readonly property bool subCardHitActive: subCard.visible && subCard.opacity > 0.01 && subCard.width > 0 && subCard.height > 0
    readonly property real subCardBoundsX: x + subCard.x
    readonly property real subCardBoundsY: y + subCard.y
    readonly property real subCardBoundsW: subCard.width
    readonly property real subCardBoundsH: subCard.height
    readonly property real totalExtentHeight: subCardHitActive
        ? Math.max(height, subCard.y + subCard.height)
        : height

    readonly property bool isActive: activeOnScreen
    readonly property bool isHovered: Config.stageLiftOnHover && !isActive && !Config.gameMode && shouldShow && satMouse.containsMouse
    readonly property bool isLaptop: Services.SystemInfo.isLaptop
    readonly property int batteryPercent: Services.SystemInfo.batteryPercent
    property real animatedBatteryPercent: batteryPercent
    readonly property int wifiBars: Services.NetworkService.wifiBars
    readonly property bool shouldShow: Config.showRightSatellite || isActive

    property var visibleWorkspaces: []
    property bool _wsInitialized: false
    property string _wsSignature: ""
    property real hoverOffsetX: isHovered ? Math.round(3 * uiScale) : 0

    function focusInput() {
        subCard.focusInput()
    }

    opacity: shouldShow ? 1.0 : 0.0
    visible: opacity > 0.01
    enabled: shouldShow
    implicitWidth: shouldShow ? (isActive ? maxPopupWidth : satSize) : 0
    implicitHeight: isActive
        ? maxPopupHeight
        : (Config.gameMode ? gameBarH : Math.max(Math.round(49 * uiScale), effectiveHeight + (Config.notchMode ? Math.round(10 * uiScale) : Math.round(15 * uiScale))))
    clip: false

    Connections {
        target: Config
        function onShowRightSatelliteChanged() {
            if (!Config.showRightSatellite) {
                Core.ShellState.closeIf("controlCenter")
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
                ? (Config.reducedMotion ? 100 : 260)
                : (Config.reducedMotion ? 80 : 220)
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    Behavior on implicitHeight {
        NumberAnimation {
            duration: root.isActive
                ? (Config.reducedMotion ? 100 : 260)
                : (Config.reducedMotion ? 80 : 220)
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }

    Behavior on animatedBatteryPercent {
        NumberAnimation {
            duration: Config.reducedMotion ? 90 : 360
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.OutQuint
        }
    }

    onAnimatedBatteryPercentChanged: ringCanvas.requestPaint()

    ListModel {
        id: wsModel
    }

    // Hidden lightweight reactive items animating each workspace arc independently
    Item {
        id: wsAnimContainer
        visible: false

        Repeater {
            id: wsRepeater
            model: wsModel

            delegate: Item {
                id: wsSeg

                required property int wsId
                required property bool focused
                required property bool exiting
                required property real targetStart
                required property real targetSweep
                required property real targetOpacity
                required property bool animateIn

                property bool _mounted: false
                readonly property bool isExiting: exiting
                readonly property color activeColor: Theme.colors.accent !== "" ? Theme.colors.accent : Theme.accent
                readonly property color normalColor: Theme.colors.fg !== "" ? Theme.colors.fg : Theme.fg

                property real startAngle: _mounted
                    ? targetStart
                    : (animateIn ? (targetStart - targetSweep / 2.0) : targetStart)
                property real sweepAngle: _mounted
                    ? targetSweep
                    : (animateIn ? 0.0 : targetSweep)
                property real arcOpacity: _mounted
                    ? targetOpacity
                    : (animateIn ? 0.0 : targetOpacity)
                property color arcColor: focused ? activeColor : normalColor

                Behavior on startAngle {
                    NumberAnimation {
                        duration: Config.reducedMotion ? 90 : 360
                        easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                    }
                }

                Behavior on sweepAngle {
                    NumberAnimation {
                        duration: Config.reducedMotion ? 90 : 360
                        easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                    }
                }

                Behavior on arcOpacity {
                    NumberAnimation {
                        duration: Config.reducedMotion ? 80 : 280
                        easing.type: Easing.OutCubic
                    }
                }

                Behavior on arcColor {
                    ColorAnimation {
                        duration: Config.reducedMotion ? 80 : 300
                        easing.type: Easing.OutCubic
                    }
                }

                onStartAngleChanged: ringCanvas.requestPaint()
                onSweepAngleChanged: ringCanvas.requestPaint()
                onArcOpacityChanged: ringCanvas.requestPaint()
                onArcColorChanged: ringCanvas.requestPaint()

                Component.onCompleted: {
                    if (animateIn) {
                        Qt.callLater(() => {
                            if (typeof wsSeg !== "undefined" && wsSeg !== null) {
                                wsSeg._mounted = true
                            }
                        })
                    } else {
                        _mounted = true
                    }
                }

                Timer {
                    interval: Config.reducedMotion ? 110 : 380
                    running: wsSeg.exiting
                    repeat: false
                    onTriggered: root.removeExitingWorkspace(wsSeg.wsId)
                }
            }
        }
    }

    function removeExitingWorkspace(id) {
        for (let i = wsModel.count - 1; i >= 0; i--) {
            const entry = wsModel.get(i)
            if (entry.wsId === id && entry.exiting) {
                wsModel.remove(i)
            }
        }
    }

    function _syncWorkspaceModel(selected) {
        const n = selected.length
        const span = 152.0
        const gap = 16.0
        const segAngle = n > 0 ? (span - gap * (n - 1)) / n : span

        const targetById = {}
        for (let i = 0; i < n; i++) {
            const startDeg = 166.0 - i * (segAngle + gap)
            targetById[selected[i].id] = {
                wsId: selected[i].id,
                focused: !!selected[i].focused,
                targetStart: startDeg,
                targetSweep: segAngle
            }
        }

        if (!_wsInitialized) {
            wsModel.clear()
            for (let i = 0; i < n; i++) {
                const tgt = targetById[selected[i].id]
                wsModel.append({
                    wsId: tgt.wsId,
                    focused: tgt.focused,
                    exiting: false,
                    targetStart: tgt.targetStart,
                    targetSweep: tgt.targetSweep,
                    targetOpacity: 1.0,
                    animateIn: false
                })
            }
            _wsInitialized = true
            ringCanvas.requestPaint()
            return
        }

        // Update existing entries or mark removed ones as exiting
        const existingIndices = {}
        for (let i = 0; i < wsModel.count; i++) {
            const item = wsModel.get(i)
            const tgt = targetById[item.wsId]
            if (tgt) {
                existingIndices[item.wsId] = true
                wsModel.setProperty(i, "exiting", false)
                wsModel.setProperty(i, "focused", tgt.focused)
                wsModel.setProperty(i, "targetStart", tgt.targetStart)
                wsModel.setProperty(i, "targetSweep", tgt.targetSweep)
                wsModel.setProperty(i, "targetOpacity", 1.0)
            } else if (!item.exiting) {
                const seg = wsRepeater.itemAt(i)
                const center = seg
                    ? (seg.startAngle - seg.sweepAngle / 2.0)
                    : (item.targetStart - item.targetSweep / 2.0)
                wsModel.setProperty(i, "exiting", true)
                wsModel.setProperty(i, "focused", false)
                wsModel.setProperty(i, "targetStart", center)
                wsModel.setProperty(i, "targetSweep", 0.0)
                wsModel.setProperty(i, "targetOpacity", 0.0)
            }
        }

        // Insert newly added active workspaces in sorted wsId order
        for (let i = 0; i < n; i++) {
            const tgt = targetById[selected[i].id]
            if (existingIndices[tgt.wsId]) continue

            let insertIdx = wsModel.count
            for (let j = 0; j < wsModel.count; j++) {
                if (wsModel.get(j).wsId > tgt.wsId) {
                    insertIdx = j
                    break
                }
            }

            wsModel.insert(insertIdx, {
                wsId: tgt.wsId,
                focused: tgt.focused,
                exiting: false,
                targetStart: tgt.targetStart,
                targetSweep: tgt.targetSweep,
                targetOpacity: 1.0,
                animateIn: true
            })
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
            root._syncWorkspaceModel(selected)
        }
    }

    Component.onCompleted: syncWorkspaces()

    onIsLaptopChanged: ringCanvas.requestPaint()

    Connections {
        target: Theme
        function onAccentChanged() { ringCanvas.requestPaint() }
        function onFgChanged() { ringCanvas.requestPaint() }
    }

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
        readonly property int targetW: root.isActive ? root.maxPopupWidth : (root.isHovered ? (root.effectiveHeight + Math.round(8 * root.uiScale)) : root.satSize)
        readonly property int targetH: root.isActive ? root.maxPopupHeight : (root.isHovered ? (root.effectiveHeight + Math.round(8 * root.uiScale)) : root.satSize)

        z: 2
        x: root.isActive ? 0 : ((parent.width - width) / 2 + root.hoverOffsetX)
        y: (root.isActive || Config.notchMode) ? 0 : (root.isHovered ? Math.round(5 * root.uiScale) : 0)
        width: root.isActive ? parent.width : targetW
        height: root.isActive ? parent.height : targetH
        swellMode: !root.isActive
        animDuration: root.isActive
            ? (Config.reducedMotion ? 100 : 260)
            : (Config.reducedMotion ? 80 : 220)
        cornerRadius: root.isActive ? Math.round(Config.islandExpandedRadius * root.uiScale) : (Math.min(width, height) / 2.0)
        topFlat: (Config.notchMode && !Config.gameMode) || (!root.isActive && Config.gameMode)
        elevated: false
        border.width: 0
        border.color: "transparent"
        color: (Config.gameMode && !root.isActive) ? "transparent" : Theme.bgAlpha
        clip: root.isActive || width > (root.effectiveHeight + Math.round(10 * root.uiScale))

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
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }
        }

        Behavior on y {
            NumberAnimation {
                duration: root.isActive
                    ? (Config.reducedMotion ? 100 : 260)
                    : (Config.reducedMotion ? 80 : 220)
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }

        // Proportional status group scaled cleanly to visualDiam (no fractional Canvas blur)
        Item {
            id: contentGroup
            anchors.centerIn: parent
            width: root.visualDiam
            height: root.visualDiam
            scale: (!Config.gameMode && root.isHovered) ? 1.16 : 1.0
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
                width: root.visualDiam + 4
                height: root.visualDiam + 4
                antialiasing: true
                visible: Config.showStatusIcons

                readonly property int ringDiam: root.visualDiam

                Component.onCompleted: requestPaint()
                onRingDiamChanged: requestPaint()
                onWidthChanged: requestPaint()
                onHeightChanged: requestPaint()
                onVisibleChanged: if (visible) requestPaint()

                Connections {
                    target: Theme
                    function onFgChanged() { ringCanvas.requestPaint() }
                    function onBorderChanged() { ringCanvas.requestPaint() }
                    function onAccentChanged() { ringCanvas.requestPaint() }
                }

                function degToRad(deg) {
                    return deg * Math.PI / 180.0
                }

                onPaint: {
                    const ctx = getContext("2d")
                    ctx.clearRect(0, 0, width, height)

                    const d = ringDiam
                    if (d <= 4) return
                    const lw = Math.max(1.5, d * 0.065)
                    const cx = width / 2.0
                    const cy = height / 2.0
                    const maxSafeR = (d / 2.0) - 2.0 - (lw / 2.0)
                    const radius = Math.min(d * 0.36, maxSafeR)
                    if (radius <= 0) return

                    ctx.lineWidth = lw
                    ctx.lineCap = "round"

                    // Top half (194° -> 346° clockwise = 152°): animated battery arc
                    const topStart = degToRad(194)
                    const topEnd = degToRad(346)
                    const topSpan = 152
                    const fgCol = Theme.colors.fg !== "" ? Theme.colors.fg : Theme.fg

                    if (root.isLaptop) {
                        ctx.beginPath()
                        ctx.arc(cx, cy, radius, topStart, topEnd, false)
                        ctx.strokeStyle = Theme.border
                        ctx.stroke()

                        const ratio = Math.max(0.0, Math.min(1.0, root.animatedBatteryPercent / 100.0))
                        if (ratio > 0) {
                            const chargeEnd = degToRad(194 + topSpan * ratio)
                            ctx.beginPath()
                            ctx.arc(cx, cy, radius, topStart, chargeEnd, false)
                            ctx.strokeStyle = fgCol
                            ctx.stroke()
                        }
                    } else {
                        ctx.beginPath()
                        ctx.arc(cx, cy, radius, topStart, topEnd, false)
                        ctx.strokeStyle = fgCol
                        ctx.stroke()
                    }

                    // Bottom half (166° -> 14° counter-clockwise = 152°): reactive animated workspaces
                    for (let pass = 0; pass < 2; pass++) {
                        const drawExiting = (pass === 0)
                        for (let i = 0; i < wsRepeater.count; i++) {
                            const seg = wsRepeater.itemAt(i)
                            if (!seg || seg.isExiting !== drawExiting) continue
                            if (seg.arcOpacity <= 0.01 || seg.sweepAngle <= 0.1) continue

                            const startDeg = seg.startAngle
                            const endDeg = startDeg - seg.sweepAngle

                            ctx.save()
                            ctx.globalAlpha = seg.arcOpacity
                            ctx.beginPath()
                            ctx.arc(cx, cy, radius, degToRad(startDeg), degToRad(endDeg), true)
                            ctx.strokeStyle = seg.arcColor
                            ctx.stroke()
                            ctx.restore()
                        }
                    }
                }
            }

            // Centered 3-arc Wi-Fi icon reflecting signal strength (proportional to visualDiam)
            WifiArcIcon {
                id: wifiCanvas
                anchors.centerIn: parent
                width: Math.max(9, Math.round(root.visualDiam * 0.36))
                height: width
                visible: Config.showStatusIcons
                bars: root.wifiBars
                activeColor: Theme.fg
                inactiveColor: Theme.border
                dotColor: root.wifiBars >= 0 ? Theme.fg : Theme.fgMuted
            }

            // Minimal Control Center glyph when status indicators are disabled
            Text {
                anchors.centerIn: parent
                visible: !Config.showStatusIcons
                text: "󰀻"
                font.family: Theme.iconFontFamily
                font.pixelSize: Math.max(10, Math.round(root.visualDiam * 0.38))
                font.italic: false
                color: root.isHovered ? Theme.fg : Theme.fgMuted
            }
        }

        ControlCenterPopup {
            id: controlCenterView
            anchors.top: parent.top
            anchors.left: parent.left
            uiScale: root.uiScale
            targetWidth: root.maxPopupWidth
            width: root.maxPopupWidth
            height: root.maxPopupHeight
            focus: root.isActive && Core.ShellState.controlCenterSubmenu === ""
            opacity: root.isActive ? 1.0 : 0.0
            visible: opacity > 0.01
            enabled: root.isActive
            onLockRequested: root.lockRequested()

            Behavior on opacity {
                NumberAnimation {
                    duration: Config.reducedMotion ? 70 : 160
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

    // Parallel OLED secondary card for Wi-Fi / Bluetooth / Sound / Display submenus
    ControlCenterSubmenuCard {
        id: subCard
        z: 1
        x: root.effectiveSubPlacement === "right" ? (root.maxPopupWidth + root.cardGap) : 0
        y: root.effectiveSubPlacement === "bottom" ? (root.maxPopupHeight + root.cardGap) : 0
        uiScale: root.uiScale
        logicalWidth: Math.max(200, Math.round(root.subCardWidth / root.uiScale))
        logicalHeight: Math.max(180, Math.round(root.subCardHeight / root.uiScale))
        placement: root.effectiveSubPlacement
        submenuName: Core.ShellState.controlCenterSubmenu
        active: root.isActive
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
                Core.ShellState.collapse("right")
            } else {
                Core.ShellState.expand("right")
            }
        }
    }
}
