import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Polkit
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services
import qs.modules.media
import qs.modules.calendar
import qs.modules.controlcenter
import qs.modules.launcher
import qs.modules.powermenu
import qs.modules.osd
import qs.modules.notifications
import qs.modules.polkit
import qs.modules.switchers

Scope {
    id: root

    signal lockRequested()

    // Shared OSD state across screens (single listener)
    property string osdLabel: "Volumen"
    property string osdGlyph: "󰕾"
    property int osdPercent: 0
    property bool osdMuted: false

    function showOsd(newLabel, newGlyph, newPercent, isMuted) {
        osdLabel = newLabel
        osdGlyph = newGlyph
        osdPercent = Math.max(0, Math.min(100, newPercent))
        osdMuted = !!isMuted
        if (Core.ShellState.open("osd")) {
            osdTimer.restart()
        }
    }

    Connections {
        target: Services.AudioService
        function onOsdTriggered(lbl, g, pct, isMuted) {
            root.showOsd(lbl, g, pct, isMuted)
        }
    }

    Connections {
        target: Services.DisplayService
        function onOsdTriggered(lbl, g, pct) {
            root.showOsd(lbl, g, pct, false)
        }
    }

    Timer {
        id: osdTimer
        interval: 1800
        repeat: false
        onTriggered: Core.ShellState.closeIf("osd")
    }

    // Shared Notification Toast listener
    Connections {
        target: Services.NotificationService
        function onToastReceived(entry) {
            if (!Core.ShellState.open("toast")) {
                Services.NotificationService.dismissToast()
            }
        }
        function onHasToastChanged() {
            if (!Services.NotificationService.hasToast) {
                Core.ShellState.closeIf("toast")
            }
        }
    }

    // Single PolkitAgent instance on D-Bus
    PolkitAgent {
        id: polkitAgent

        onAuthenticationRequestStarted: {
            Core.ShellState.open("polkit")
        }

        onIsActiveChanged: {
            if (!isActive) {
                Core.ShellState.closeIf("polkit")
            }
        }
    }

    Variants {
        model: Quickshell.screens

        Scope {
            id: screenScope
            required property var modelData

            readonly property bool isActiveScreen: {
                const mon = Hyprland.focusedMonitor
                if (!mon) return true
                if (Quickshell.screens.length <= 1) return true
                return mon.name === modelData.name
            }

            readonly property string modeHere: isActiveScreen && Core.ShellState.isExpanded
                ? Core.ShellState.activeMode
                : "idle"

            readonly property string stageModeHere: (modeHere === "controlCenter" || modeHere === "media")
                ? "idle"
                : modeHere
            readonly property bool isExpandedHere: modeHere !== "idle"
            readonly property bool isStageExpandedHere: stageModeHere !== "idle"
            readonly property bool isIdleHovered: Config.stageLiftOnHover
                && !Config.gameMode
                && !isExpandedHere
                && Core.ShellState.activeMode === "idle"
                && idleHoverArea.containsMouse
            property real gameProgress: Config.gameMode ? 1.0 : 0.0

            Behavior on gameProgress {
                NumberAnimation {
                    duration: Config.reducedMotion ? 120 : 420
                    easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                }
            }
            readonly property real uiScale: Config.islandScale
            readonly property int effectiveHeight: Math.round(Config.islandHeight * uiScale)
            readonly property int effectiveCollapsedWidth: Math.max(
                Math.round(Config.islandCollapsedWidth * uiScale),
                Math.ceil(idlePill.clockImplicitWidth) + Math.round(24 * uiScale)
            )
            readonly property int gameBarH: Math.round(Config.gameModeBarHeight * uiScale)
            readonly property int gameClockW: Math.max(
                Math.round(Math.min(Config.islandCollapsedWidth, 68) * uiScale),
                Math.ceil(idlePill.clockImplicitWidth * Config.gameModeIconScale) + Math.round(24 * uiScale)
            )
            property real animatedGameClockW: gameClockW

            Behavior on animatedGameClockW {
                NumberAnimation {
                    duration: Config.reducedMotion ? 100 : 360
                    easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                }
            }
            readonly property int gamePopupY: Math.round((Config.gameModeBarHeight + Config.gameModePopupGap) * uiScale)

            readonly property bool satellitesFitWideSwitcher: (screenScope.modelData.width || 1280) >= (targetWidthFor("wallpaperPicker") + Math.round(108 * uiScale))
            readonly property bool showSatellitesHere: !isExpandedHere
                || modeHere === "clockWeek"
                || modeHere === "calendar"
                || modeHere === "launcher"
                || modeHere === "powerMenu"
                || modeHere === "media"
                || modeHere === "controlCenter"
                || modeHere === "toast"
                || ((modeHere === "wallpaperPicker" || modeHere === "themePicker") && satellitesFitWideSwitcher)

            function targetWidthFor(mode) {
                switch (mode) {
                case "launcher":
                    return Math.round(Config.launcherWidth * uiScale)
                case "controlCenter":
                    return Math.round(Config.ccWidth * uiScale)
                case "clockWeek":
                    return Math.round(248 * uiScale)
                case "calendar":
                    return Math.round(294 * uiScale)
                case "media":
                    return Math.round(396 * uiScale)
                case "powerMenu":
                    return Math.round(392 * uiScale)
                case "themePicker":
                case "wallpaperPicker": {
                    const maxBase = Math.max(300, Math.round((screenScope.modelData.width || 1280) / uiScale) - 140)
                    return Math.round(Math.min(780, maxBase) * uiScale)
                }
                case "polkit":
                    return Math.round(420 * uiScale)
                case "osd":
                    return Math.round(290 * uiScale)
                case "toast":
                    return Math.round(Config.notifToastWidth * uiScale)
                default:
                    return Config.gameMode ? gameClockW : effectiveCollapsedWidth
                }
            }

            function targetHeightFor(mode) {
                switch (mode) {
                case "launcher": {
                    const topPad = Config.gameMode ? gamePopupY : (Config.notchMode ? 0 : Config.islandTopGap)
                    const maxH = Math.max(200, (screenScope.modelData.height || 900) - topPad - 24)
                    return Math.min(maxH, Math.round(launcherView.desiredHeight * uiScale))
                }
                case "controlCenter": {
                    const topPad = Config.gameMode ? gamePopupY : (Config.notchMode ? 0 : Config.islandTopGap)
                    const maxH = Math.max(280, (screenScope.modelData.height || 900) - topPad - 24)
                    return Math.min(maxH, rightSat.desiredPopupHeight)
                }
                case "clockWeek":
                    return Math.round((Config.clockWeekShowBigClock ? 112 : 72) * uiScale)
                case "calendar":
                    return Math.round(322 * uiScale)
                case "media":
                    return Math.round(206 * uiScale)
                case "powerMenu":
                    return Math.round(160 * uiScale)
                case "themePicker":
                case "wallpaperPicker":
                    return Math.round(224 * uiScale)
                case "polkit":
                    return Math.round(polkitView.desiredHeight * uiScale)
                case "osd":
                    return Math.round(58 * uiScale)
                case "toast":
                    return Math.round(toastView.desiredHeight * uiScale)
                default:
                    return Config.gameMode ? gameBarH : effectiveHeight
                }
            }

            // Transparent click-outside scrim for open interactive popups
            PanelWindow {
                id: scrimWin
                screen: screenScope.modelData
                visible: screenScope.isActiveScreen && Core.ShellState.showScrim

                anchors { top: true; bottom: true; left: true; right: true }
                exclusionMode: ExclusionMode.Ignore
                WlrLayershell.layer: WlrLayer.Top
                WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
                color: Qt.rgba(0, 0, 0, 0.22)

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    onClicked: Core.ShellState.close()
                }
            }

            // Primary Dynamic Island window anchored to top edge
            PanelWindow {
                id: islandWin
                screen: screenScope.modelData

                readonly property int idleThresholdH: screenScope.effectiveHeight + Math.round(20 * screenScope.uiScale)

                anchors { top: true; left: true; right: true }
                exclusionMode: ExclusionMode.Normal
                exclusiveZone: Config.gameMode
                    ? screenScope.gameBarH
                    : (screenScope.effectiveHeight + (Config.notchMode ? 0 : Config.islandTopGap))

                implicitHeight: (screenScope.isExpandedHere || stageSlot.height > idleThresholdH || leftSat.height > idleThresholdH || rightSat.totalExtentHeight > idleThresholdH)
                    ? Math.min((screenScope.modelData.height || 900) - 16, Math.max(Math.round(620 * Math.max(1.0, screenScope.uiScale)), stageContainer.targetH + 16, Math.ceil(rightSat.totalExtentHeight) + 16) + (Config.gameMode ? screenScope.gamePopupY : (Config.notchMode ? 0 : Config.islandTopGap)))
                    : ((Config.gameMode && screenScope.gameProgress > 0.99)
                        ? screenScope.gameBarH
                        : ((Config.notchMode ? 0 : Config.islandTopGap) + Math.max(60, screenScope.effectiveHeight + Math.round(26 * screenScope.uiScale))))

                color: "transparent"
                WlrLayershell.layer: (Core.ShellState.isInteractive || Core.ShellState.needsKeyboardFocus)
                    ? WlrLayer.Overlay
                    : WlrLayer.Top
                WlrLayershell.keyboardFocus: (screenScope.isActiveScreen && Core.ShellState.needsKeyboardFocus)
                    ? WlrKeyboardFocus.Exclusive
                    : WlrKeyboardFocus.None

                mask: Region {
                    Region { item: clusterHitRegion }
                    Region { item: gameBarHitRegion }
                    Region { item: rightSubCardHitRegion }
                }

                FocusScope {
                    id: focusScope
                    anchors.fill: parent
                    focus: screenScope.isActiveScreen && Core.ShellState.needsKeyboardFocus
                    readonly property bool winActive: Window.active

                    function restoreFocusForMode() {
                        if (!screenScope.isActiveScreen || !Core.ShellState.needsKeyboardFocus) return
                        switch (screenScope.modeHere) {
                        case "launcher":
                            launcherView.focusInput()
                            break
                        case "themePicker":
                            themePickerView.focusInput()
                            break
                        case "wallpaperPicker":
                            if (wallpaperPickerLoader.item) {
                                wallpaperPickerLoader.item.focusInput()
                            }
                            break
                        case "powerMenu":
                            powerMenuView.focusInput()
                            break
                        case "polkit":
                            polkitView.focusInput()
                            break
                        case "controlCenter":
                            rightSat.focusInput()
                            break
                        }
                    }

                    onWinActiveChanged: {
                        if (winActive && focus) {
                            Qt.callLater(() => focusScope.restoreFocusForMode())
                        }
                    }

                    onFocusChanged: {
                        if (focus) {
                            Qt.callLater(() => {
                                focusScope.forceActiveFocus()
                                focusScope.restoreFocusForMode()
                            })
                        }
                    }

                    Connections {
                        target: Core.ShellState
                        function onActiveModeChanged() {
                            Qt.callLater(() => focusScope.restoreFocusForMode())
                        }
                        function onTextInputFocusedChanged() {
                            Qt.callLater(() => focusScope.restoreFocusForMode())
                        }
                    }

                    Keys.onEscapePressed: {
                        if (screenScope.stageModeHere === "powerMenu") {
                            powerMenuView.cancelPendingConfirm()
                        } else if (screenScope.stageModeHere === "polkit" && polkitAgent.flow) {
                            polkitAgent.flow.cancelAuthenticationRequest()
                        }
                        Core.ShellState.close()
                    }

                    Item {
                        id: gameBarHitRegion
                        x: 0
                        y: 0
                        width: Config.gameMode ? focusScope.width : 0
                        height: Config.gameMode ? screenScope.gameBarH : 0
                    }

                    Item {
                        id: rightSubCardHitRegion
                        x: rightSat.subCardHitActive ? rightSat.subCardBoundsX : 0
                        y: rightSat.subCardHitActive ? rightSat.subCardBoundsY : 0
                        width: rightSat.subCardHitActive ? rightSat.subCardBoundsW : 0
                        height: rightSat.subCardHitActive ? rightSat.subCardBoundsH : 0
                    }

                    Item {
                        id: clusterHitRegion
                        readonly property bool leftHitActive: leftSat.visible && leftSat.opacity > 0.01 && leftSat.width > 0
                        readonly property bool rightHitActive: rightSat.visible && rightSat.opacity > 0.01 && rightSat.width > 0
                        readonly property real minLeft: {
                            if (Config.gameMode && screenScope.isExpandedHere) {
                                if (leftSat.isActive) return leftSat.x
                                if (rightSat.isActive) return rightSat.x
                                return stageSlot.x
                            }
                            let left = stageSlot.x
                            if (leftHitActive) left = Math.min(left, leftSat.x)
                            if (rightHitActive) left = Math.min(left, rightSat.x)
                            return left
                        }
                        readonly property real maxRight: {
                            if (Config.gameMode && screenScope.isExpandedHere) {
                                if (leftSat.isActive) return leftSat.x + leftSat.width
                                if (rightSat.isActive) return rightSat.x + rightSat.width
                                return stageSlot.x + stageSlot.width
                            }
                            let right = stageSlot.x + stageSlot.width
                            if (leftHitActive) right = Math.max(right, leftSat.x + leftSat.width)
                            if (rightHitActive) right = Math.max(right, rightSat.x + rightSat.width)
                            return right
                        }
                        readonly property real maxBottom: Math.max(
                            stageSlot.y + stageSlot.height,
                            leftHitActive ? (leftSat.y + leftSat.height) : 0,
                            rightHitActive ? (rightSat.y + rightSat.height) : 0
                        )
                        x: (Config.gameMode && !screenScope.isExpandedHere) ? 0 : Math.max(0, minLeft - 12)
                        y: (Config.gameMode && screenScope.isExpandedHere) ? (screenScope.gameBarH + 2) : 0
                        width: (Config.gameMode && !screenScope.isExpandedHere) ? 0 : (maxRight - Math.max(0, minLeft - 12) + 12)
                        height: (Config.gameMode && !screenScope.isExpandedHere)
                            ? 0
                            : (Config.gameMode && screenScope.isExpandedHere
                                ? Math.max(0, maxBottom - (screenScope.gameBarH + 2) + 12)
                                : Math.max(maxBottom + 8, screenScope.effectiveHeight + Math.round(22 * screenScope.uiScale)))
                    }

                    Item {
                        id: islandCluster
                        anchors.fill: parent
                        clip: false

                        readonly property int topOffset: Math.round((Config.notchMode ? 0 : Config.islandTopGap) * (1.0 - screenScope.gameProgress))
                        readonly property real centerClockX: Math.round((islandCluster.width - screenScope.animatedGameClockW) / 2)
                        readonly property real gameSatGap: Math.round(Config.gameModeClusterGap * screenScope.uiScale)
                        property real satGap: Math.round(Config.islandSatelliteGap * screenScope.uiScale)

                        readonly property real baseStageX: Math.round((islandCluster.width - stageSlot.width) / 2)
                        readonly property real baseRightNormalX: baseStageX + stageSlot.width + satGap
                        readonly property real maxClusterShiftLeft: Math.max(
                            0,
                            baseStageX - (leftSat.shouldShow ? (leftSat.width + satGap) : 0) - 12
                        )
                        readonly property real targetClusterShiftX: (!Config.gameMode
                                && rightSat.isActive
                                && rightSat.subCardOpen
                                && rightSat.effectiveSubPlacement === "right")
                            ? Math.min(
                                maxClusterShiftLeft,
                                Math.max(0, (baseRightNormalX + rightSat.maxPopupWidth + rightSat.cardGap + rightSat.subCardWidth) - (islandCluster.width - 12))
                            )
                            : 0
                        property real animatedClusterShiftX: targetClusterShiftX

                        Behavior on animatedClusterShiftX {
                            NumberAnimation {
                                duration: Config.reducedMotion ? 90 : 220
                                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                            }
                        }

                        Behavior on satGap {
                            NumberAnimation {
                                duration: Config.reducedMotion ? 100 : 360
                                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                            }
                        }

                        // Dedicated full-width OLED black top bar sliding down in Game Mode (behind the 3 centered islands)
                        Rectangle {
                            id: gameTopBar
                            x: 0
                            y: Config.gameMode ? 0 : -screenScope.gameBarH
                            width: islandCluster.width
                            height: screenScope.gameBarH
                            radius: 0
                            border.width: 0
                            color: "#000000"
                            opacity: Config.gameMode ? 1.0 : 0.0
                            visible: opacity > 0.01
                            z: 1

                            Behavior on y {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 110 : 380
                                    easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                }
                            }

                            Behavior on opacity {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 110 : 380
                                    easing.type: Easing.OutQuint
                                }
                            }
                        }

                        LeftSatellite {
                            id: leftSat
                            readonly property real normalX: stageSlot.x - islandCluster.satGap - width
                            readonly property real gameX: Math.max(10, islandCluster.centerClockX - islandCluster.gameSatGap - width)
                            x: Math.round(normalX + (gameX - normalX) * screenScope.gameProgress)
                            y: (Config.gameMode && leftSat.isActive) ? screenScope.gamePopupY : islandCluster.topOffset
                            width: leftSat.implicitWidth
                            height: leftSat.implicitHeight
                            z: leftSat.isActive ? 4 : 2
                            maxPopupWidth: Math.min(Math.round(396 * screenScope.uiScale), Math.max(280, (screenScope.modelData.width || 1280) - 180))
                            maxPopupHeight: Math.round(206 * screenScope.uiScale)
                            activeOnScreen: screenScope.modeHere === "media"
                            visible: screenScope.showSatellitesHere && (leftSat.shouldShow || leftSat.opacity > 0.01)

                            Behavior on y {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 100 : (Config.gameMode ? 320 : 420)
                                    easing.type: Config.gameMode ? Easing.OutQuint : (Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline)
                                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                }
                            }
                        }

                        Item {
                            id: stageSlot
                            x: Math.round(islandCluster.baseStageX - islandCluster.animatedClusterShiftX)
                            y: (Config.gameMode && screenScope.isStageExpandedHere) ? screenScope.gamePopupY : islandCluster.topOffset
                            width: stageContainer.implicitWidth
                            height: stageContainer.implicitHeight
                            z: screenScope.isStageExpandedHere ? 3 : 2

                            Behavior on y {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 100 : (Config.gameMode ? 320 : 420)
                                    easing.type: Config.gameMode ? Easing.OutQuint : (Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline)
                                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                }
                            }

                            IslandSurface {
                                id: stageContainer

                                readonly property int targetW: screenScope.targetWidthFor(screenScope.stageModeHere)
                                readonly property int targetH: screenScope.targetHeightFor(screenScope.stageModeHere)
                                readonly property real effectiveCollapsedRadius: Math.min(Math.round(Config.islandCollapsedRadius * screenScope.uiScale), screenScope.effectiveHeight / 2.0)
                                readonly property real collapsedRadius: Config.gameMode
                                    ? 0
                                    : (Config.islandCollapsedRadius >= Math.floor(Config.islandHeight / 2)
                                        ? (screenScope.effectiveHeight / 2.0)
                                        : effectiveCollapsedRadius)
                                readonly property real expandedRadius: Math.round(Config.islandExpandedRadius * screenScope.uiScale)
                                readonly property real collapsedMinDim: Config.gameMode ? screenScope.gameBarH : screenScope.effectiveHeight
                                readonly property real morphT: Math.max(0.0, Math.min(1.0, (Math.min(width, height) - collapsedMinDim) / Math.max(1.0, 12.0 * screenScope.uiScale)))
                                readonly property bool hoverScaleActive: Config.stageLiftOnHover
                                    && !screenScope.isExpandedHere
                                    && Core.ShellState.activeMode === "idle"
                                    && idleHoverArea.containsMouse
                                    && (Config.gameMode || width <= (screenScope.effectiveCollapsedWidth + Math.round(10 * screenScope.uiScale)))

                                x: 0
                                y: (hoverScaleActive && !Config.notchMode && !Config.gameMode) ? Math.round(5 * screenScope.uiScale) : 0
                                width: implicitWidth
                                height: implicitHeight
                                implicitWidth: Math.min(targetW, Math.max(Math.round(76 * screenScope.uiScale), (screenScope.modelData.width || 1280) - 120))
                                implicitHeight: targetH
                                color: (Config.gameMode && !screenScope.isStageExpandedHere) ? "transparent" : Theme.bgAlpha
                                topFlat: (Config.notchMode && !Config.gameMode) || (Config.gameMode && !screenScope.isStageExpandedHere)
                                swellMode: !screenScope.isStageExpandedHere
                                cornerRadius: {
                                    if (screenScope.stageModeHere === "toast") {
                                        return Math.min(expandedRadius, height / 2.0)
                                    }
                                    if (Config.gameMode && !screenScope.isStageExpandedHere) return 0
                                    return collapsedRadius + (expandedRadius - collapsedRadius) * morphT
                                }
                                elevated: screenScope.isStageExpandedHere
                                    && screenScope.stageModeHere !== "clockWeek"
                                    && screenScope.stageModeHere !== "calendar"
                                    && screenScope.stageModeHere !== "launcher"
                                    && screenScope.stageModeHere !== "powerMenu"
                                    && screenScope.stageModeHere !== "wallpaperPicker"
                                    && screenScope.stageModeHere !== "themePicker"
                                    && screenScope.stageModeHere !== "toast"
                                    && screenScope.stageModeHere !== "polkit"
                                clip: screenScope.isStageExpandedHere || width > (screenScope.effectiveCollapsedWidth + Math.round(24 * screenScope.uiScale))
                                transformOrigin: (Config.gameMode && !screenScope.isStageExpandedHere)
                                    ? Item.Center
                                    : (Config.notchMode ? Item.Top : Item.Center)
                                scale: hoverScaleActive ? (Config.gameMode ? 1.08 : 1.16) : 1.0

                                Behavior on y {
                                    NumberAnimation {
                                        duration: Config.reducedMotion ? 90 : 200
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                Behavior on scale {
                                    NumberAnimation {
                                        duration: Config.reducedMotion ? 90 : 200
                                        easing.type: Easing.OutCubic
                                    }
                                }

                                Behavior on implicitWidth {
                                    NumberAnimation {
                                        duration: !screenScope.isStageExpandedHere
                                            ? (Config.reducedMotion ? 100 : 360)
                                            : (Config.reducedMotion ? 120 : 420)
                                        easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                    }
                                }

                                Behavior on implicitHeight {
                                    NumberAnimation {
                                        duration: !screenScope.isStageExpandedHere
                                            ? (Config.reducedMotion ? 100 : 360)
                                            : (Config.reducedMotion ? 120 : 420)
                                        easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                    }
                                }

                                IdlePill {
                                    id: idlePill
                                    anchors.fill: parent
                                    isIdleHovered: screenScope.isIdleHovered
                                    isGameBarHovered: Config.gameMode && !screenScope.isExpandedHere && Core.ShellState.activeMode === "idle" && idleHoverArea.containsMouse
                                    opacity: !screenScope.isStageExpandedHere ? 1.0 : 0.0
                                    visible: opacity > 0.01
                                    enabled: !screenScope.isStageExpandedHere

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Config.reducedMotion ? 80 : 240
                                            easing.type: Easing.OutCubic
                                        }
                                    }
                                }

                                // Scaled host keeping expanded popups and click targets 1:1 at any islandScale
                                FocusScope {
                                    id: expandedStageHost
                                    anchors.centerIn: parent
                                    width: Math.round(stageContainer.width / screenScope.uiScale)
                                    height: Math.round(stageContainer.height / screenScope.uiScale)
                                    scale: screenScope.uiScale
                                    focus: screenScope.isStageExpandedHere

                                    ClockWeekView {
                                        anchors.fill: parent
                                        opacity: screenScope.stageModeHere === "clockWeek" ? 1.0 : 0.0
                                        visible: opacity > 0.01
                                        enabled: screenScope.stageModeHere === "clockWeek"

                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: Config.reducedMotion ? 80 : 240
                                                easing.type: Easing.OutCubic
                                            }
                                        }
                                    }

                                    CalendarPopup {
                                        anchors.fill: parent
                                        opacity: screenScope.stageModeHere === "calendar" ? 1.0 : 0.0
                                        visible: opacity > 0.01
                                        enabled: screenScope.stageModeHere === "calendar"

                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: Config.reducedMotion ? 80 : 240
                                                easing.type: Easing.OutCubic
                                            }
                                        }
                                    }

                                    LauncherView {
                                        id: launcherView
                                        anchors.fill: parent
                                        focus: screenScope.stageModeHere === "launcher"
                                        opacity: screenScope.stageModeHere === "launcher" ? 1.0 : 0.0
                                        visible: opacity > 0.01
                                        enabled: screenScope.stageModeHere === "launcher"

                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: Config.reducedMotion ? 80 : 220
                                                easing.type: Easing.OutCubic
                                            }
                                        }
                                    }

                                    PowerMenuView {
                                        id: powerMenuView
                                        anchors.fill: parent
                                        focus: screenScope.stageModeHere === "powerMenu"
                                        opacity: screenScope.stageModeHere === "powerMenu" ? 1.0 : 0.0
                                        visible: opacity > 0.01
                                        enabled: screenScope.stageModeHere === "powerMenu"

                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: Config.reducedMotion ? 80 : 220
                                                easing.type: Easing.OutCubic
                                            }
                                        }

                                        onLockRequested: root.lockRequested()
                                    }

                                    OsdView {
                                        anchors.fill: parent
                                        visible: screenScope.stageModeHere === "osd"
                                        label: root.osdLabel
                                        glyph: root.osdGlyph
                                        percent: root.osdPercent
                                        muted: root.osdMuted
                                    }

                                    NotificationToastView {
                                        id: toastView
                                        anchors.fill: parent
                                        opacity: screenScope.stageModeHere === "toast" ? 1.0 : 0.0
                                        visible: opacity > 0.01
                                        enabled: screenScope.stageModeHere === "toast"

                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: Config.reducedMotion ? 80 : 220
                                                easing.type: Easing.OutCubic
                                            }
                                        }
                                    }

                                    PolkitView {
                                        id: polkitView
                                        anchors.fill: parent
                                        focus: screenScope.stageModeHere === "polkit"
                                        opacity: screenScope.stageModeHere === "polkit" ? 1.0 : 0.0
                                        visible: opacity > 0.01
                                        enabled: screenScope.stageModeHere === "polkit"
                                        flow: polkitAgent.flow

                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: Config.reducedMotion ? 80 : 220
                                                easing.type: Easing.OutCubic
                                            }
                                        }

                                        onCancelRequested: {
                                            if (polkitAgent.flow) {
                                                polkitAgent.flow.cancelAuthenticationRequest()
                                            }
                                            Core.ShellState.closeIf("polkit")
                                        }
                                    }

                                    ThemePickerView {
                                        id: themePickerView
                                        anchors.fill: parent
                                        focus: screenScope.stageModeHere === "themePicker"
                                        opacity: screenScope.stageModeHere === "themePicker" ? 1.0 : 0.0
                                        visible: opacity > 0.01
                                        enabled: screenScope.stageModeHere === "themePicker"

                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: Config.reducedMotion ? 80 : 220
                                                easing.type: Easing.OutCubic
                                            }
                                        }
                                    }

                                    Loader {
                                        id: wallpaperPickerLoader
                                        anchors.fill: parent
                                        readonly property bool targetOpen: screenScope.stageModeHere === "wallpaperPicker"
                                        property bool closingHold: false
                                        active: targetOpen || closingHold
                                        focus: targetOpen
                                        opacity: targetOpen ? 1.0 : 0.0
                                        visible: opacity > 0.01
                                        enabled: targetOpen

                                        onTargetOpenChanged: {
                                            if (targetOpen) {
                                                wallpaperUnloadTimer.stop()
                                                closingHold = false
                                            } else if (active) {
                                                closingHold = true
                                                wallpaperUnloadTimer.restart()
                                            }
                                        }

                                        onLoaded: {
                                            if (targetOpen) {
                                                Qt.callLater(() => {
                                                    if (wallpaperPickerLoader.item && screenScope.stageModeHere === "wallpaperPicker") {
                                                        wallpaperPickerLoader.item.focusInput()
                                                    }
                                                })
                                            }
                                        }

                                        Timer {
                                            id: wallpaperUnloadTimer
                                            interval: Config.reducedMotion ? 120 : 380
                                            repeat: false
                                            onTriggered: {
                                                if (!wallpaperPickerLoader.targetOpen) {
                                                    wallpaperPickerLoader.closingHold = false
                                                }
                                            }
                                        }

                                        Behavior on opacity {
                                            NumberAnimation {
                                                duration: Config.reducedMotion ? 80 : 220
                                                easing.type: Easing.OutCubic
                                            }
                                        }

                                        sourceComponent: WallpaperPickerView {
                                            focus: wallpaperPickerLoader.targetOpen
                                            enabled: wallpaperPickerLoader.targetOpen
                                        }
                                    }
                                }

                                // Unified right-click handler: step back one level or close to idle
                                TapHandler {
                                    enabled: screenScope.isStageExpandedHere
                                        && screenScope.stageModeHere !== "polkit"
                                        && screenScope.stageModeHere !== "powerMenu"
                                        && screenScope.stageModeHere !== "toast"
                                    acceptedButtons: Qt.RightButton
                                    onTapped: Core.ShellState.collapse()
                                }
                            }

                            // Anti-flicker hover/click area anchored at y: 0
                            MouseArea {
                                id: idleHoverArea
                                x: 0
                                y: 0
                                width: stageSlot.width
                                height: Config.gameMode
                                    ? stageSlot.height
                                    : Math.max(stageSlot.height, screenScope.effectiveHeight + (Config.notchMode ? Math.round(10 * screenScope.uiScale) : Math.round(15 * screenScope.uiScale)))
                                z: 10
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                visible: !screenScope.isExpandedHere && Core.ShellState.activeMode === "idle"
                                enabled: visible
                                cursorShape: Qt.PointingHandCursor
                                onClicked: (mouse) => {
                                    if (mouse.button === Qt.RightButton) {
                                        Core.ShellState.collapse("center")
                                    } else {
                                        Core.ShellState.expand("center")
                                    }
                                }
                                onWheel: (wheel) => {
                                    const dir = wheel.angleDelta.y > 0 ? "e-1" : "e+1"
                                    Hyprland.dispatch(
                                        Hyprland.usingLua
                                            ? `hl.dsp.focus({ workspace = "${dir}" })`
                                            : `workspace ${dir}`
                                    )
                                }
                            }
                        }

                        RightSatellite {
                            id: rightSat
                            readonly property real normalX: stageSlot.x + stageSlot.width + islandCluster.satGap
                            readonly property real gameNeededWidth: (rightSat.isActive && rightSat.subCardOpen && rightSat.effectiveSubPlacement === "right")
                                ? (rightSat.maxPopupWidth + rightSat.cardGap + rightSat.subCardWidth)
                                : width
                            readonly property real gameOverflowX: Math.max(0, (islandCluster.centerClockX + screenScope.animatedGameClockW + islandCluster.gameSatGap + gameNeededWidth) - (islandCluster.width - 10))
                            property real animatedGameOverflowX: gameOverflowX
                            readonly property real gameX: Math.max(10, islandCluster.centerClockX + screenScope.animatedGameClockW + islandCluster.gameSatGap - animatedGameOverflowX)

                            Behavior on animatedGameOverflowX {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 90 : 220
                                    easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                }
                            }

                            x: Math.round(normalX + (gameX - normalX) * screenScope.gameProgress)
                            y: (Config.gameMode && rightSat.isActive) ? screenScope.gamePopupY : islandCluster.topOffset
                            width: rightSat.implicitWidth
                            height: rightSat.implicitHeight
                            z: rightSat.isActive ? 4 : 2
                            focus: screenScope.modeHere === "controlCenter"
                            screenWidth: screenScope.modelData.width || 1280
                            screenHeight: screenScope.modelData.height || 900
                            availableRightClusterWidth: (screenScope.modelData.width || 1280) - 24 - (Config.gameMode
                                ? 0
                                : (stageSlot.width + islandCluster.satGap + (leftSat.shouldShow ? (leftSat.width + islandCluster.satGap) : 0)))
                            selfY: (Config.gameMode && rightSat.isActive) ? screenScope.gamePopupY : islandCluster.topOffset
                            maxPopupWidth: Math.min(Math.round(Config.ccWidth * screenScope.uiScale), Math.max(280, (screenScope.modelData.width || 1280) - 180))
                            maxPopupHeight: Math.min(Math.max(240, (screenScope.modelData.height || 900) - (Config.gameMode ? screenScope.gamePopupY : (Config.notchMode ? 0 : Config.islandTopGap)) - 24), rightSat.desiredPopupHeight)
                            activeOnScreen: screenScope.modeHere === "controlCenter"
                            visible: screenScope.showSatellitesHere && (rightSat.shouldShow || rightSat.opacity > 0.01)
                            onLockRequested: root.lockRequested()

                            Behavior on y {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 80 : (Config.gameMode ? 240 : 260)
                                    easing.type: Config.gameMode ? Easing.OutQuint : (Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline)
                                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
