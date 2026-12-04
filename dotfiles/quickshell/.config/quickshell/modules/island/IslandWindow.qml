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
            readonly property bool satellitesFitWideSwitcher: (screenScope.modelData.width || 1280) >= (targetWidthFor("wallpaperPicker") + 108)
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
                    return Config.launcherWidth
                case "controlCenter":
                    return 440
                case "clockWeek":
                    return 248
                case "calendar":
                    return 294
                case "media":
                    return 400
                case "powerMenu":
                    return 500
                case "themePicker":
                case "wallpaperPicker":
                    return Math.min(780, Math.max(300, (screenScope.modelData.width || 1280) - 140))
                case "polkit":
                    return 420
                case "osd":
                    return 290
                case "toast":
                    return 360
                default:
                    return Config.gameMode
                        ? (screenScope.modelData.width || 1280)
                        : (isIdleHovered ? 112 : Config.collapsedWidth)
                }
            }

            function targetHeightFor(mode) {
                switch (mode) {
                case "launcher":
                    return launcherView.desiredHeight
                case "controlCenter":
                    return Math.min((screenScope.modelData.height || 900) - 48, Math.max(460, Config.expandedHeight + 80))
                case "clockWeek":
                    return 112
                case "calendar":
                    return 322
                case "media":
                    return 206
                case "powerMenu":
                    return 150
                case "themePicker":
                case "wallpaperPicker":
                    return 224
                case "polkit":
                    return 240
                case "osd":
                    return 58
                case "toast":
                    return 68
                default:
                    return Config.gameMode ? 26 : (isIdleHovered ? 44 : Config.collapsedHeight)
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

                anchors { top: true; left: true; right: true }
                exclusionMode: ExclusionMode.Normal
                exclusiveZone: Config.gameMode
                    ? 26
                    : (Config.collapsedHeight + (Config.notchMode ? 0 : Config.edgeGap))

                implicitHeight: (screenScope.isExpandedHere || stageSlot.height > 54 || leftSat.height > 54 || rightSat.height > 54)
                    ? Math.min((screenScope.modelData.height || 900) - 24, 580)
                    : ((Config.gameMode && screenScope.gameProgress > 0.99)
                        ? 26
                        : ((Config.notchMode ? 0 : Config.edgeGap) + 60))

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
                            wallpaperPickerView.focusInput()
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
                        if (screenScope.stageModeHere === "powerMenu" && powerMenuView.cancelPendingConfirm()) {
                            return
                        }
                        Core.ShellState.close()
                    }

                    Item {
                        id: gameBarHitRegion
                        x: 0
                        y: 0
                        width: Config.gameMode ? focusScope.width : 0
                        height: Config.gameMode ? 26 : 0
                    }

                    Item {
                        id: clusterHitRegion
                        readonly property real minLeft: {
                            if (Config.gameMode && screenScope.isExpandedHere) {
                                if (leftSat.isActive) return leftSat.x
                                if (rightSat.isActive) return rightSat.x
                                return stageSlot.x
                            }
                            return Math.min(stageSlot.x, leftSat.visible ? leftSat.x : stageSlot.x)
                        }
                        readonly property real maxRight: {
                            if (Config.gameMode && screenScope.isExpandedHere) {
                                if (leftSat.isActive) return leftSat.x + leftSat.width
                                if (rightSat.isActive) return rightSat.x + rightSat.width
                                return stageSlot.x + stageSlot.width
                            }
                            return Math.max(
                                stageSlot.x + stageSlot.width,
                                rightSat.visible ? (rightSat.x + rightSat.width) : (stageSlot.x + stageSlot.width)
                            )
                        }
                        readonly property real maxBottom: Math.max(
                            stageSlot.y + stageSlot.height,
                            leftSat.visible ? (leftSat.y + leftSat.height) : 0,
                            rightSat.visible ? (rightSat.y + rightSat.height) : 0
                        )
                        x: (Config.gameMode && !screenScope.isExpandedHere) ? 0 : (minLeft - 12)
                        y: (Config.gameMode && screenScope.isExpandedHere) ? 30 : 0
                        width: (Config.gameMode && !screenScope.isExpandedHere) ? 0 : (maxRight - minLeft + 24)
                        height: (Config.gameMode && !screenScope.isExpandedHere)
                            ? 0
                            : (Config.gameMode && screenScope.isExpandedHere
                                ? Math.max(0, maxBottom - 30 + 12)
                                : Math.max(maxBottom, 56))
                    }

                    Item {
                        id: islandCluster
                        anchors.fill: parent
                        clip: false

                        readonly property int topOffset: Math.round((Config.notchMode ? 0 : Config.edgeGap) * (1.0 - screenScope.gameProgress))
                        property real satGap: screenScope.isIdleHovered ? 12 : 8

                        Behavior on satGap {
                            NumberAnimation {
                                duration: Config.reducedMotion ? 100 : 360
                                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                            }
                        }

                        // Persistent 26px top bar while a floating popup is open during Game Mode
                        IslandSurface {
                            id: gameTopBar
                            x: 0
                            y: 0
                            width: islandCluster.width
                            height: 26
                            cornerRadius: 0
                            topFlat: true
                            elevated: false
                            border.width: 0
                            border.color: "transparent"
                            color: Theme.bgAlpha
                            z: 2
                            visible: Config.gameMode && screenScope.isExpandedHere

                            // Left satellite indicator while MediaPopup is floating below
                            Item {
                                x: 10
                                y: 0
                                width: 26
                                height: 26
                                visible: leftSat.shouldShow && leftSat.isActive

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 22
                                    height: 22
                                    radius: 11
                                    color: Theme.colors.surface
                                    opacity: barLeftMouse.containsMouse ? 1.0 : 0.0
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰎈"
                                    font.family: Theme.iconFontFamily
                                    font.pixelSize: 10
                                    color: Theme.fg
                                }

                                MouseArea {
                                    id: barLeftMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Core.ShellState.close()
                                }
                            }

                            // Centered clock inside persistent Game Mode bar
                            Text {
                                anchors.centerIn: parent
                                text: idlePill.timeText
                                font.family: Theme.fonts.ui
                                font.italic: false
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: Theme.fg
                            }

                            MouseArea {
                                anchors.centerIn: parent
                                width: 92
                                height: 26
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (screenScope.modeHere === "clockWeek" || screenScope.modeHere === "calendar") {
                                        Core.ShellState.close()
                                    } else {
                                        Core.ShellState.expand("center")
                                    }
                                }
                            }

                            // Right satellite indicator while ControlCenterPopup is floating below
                            Item {
                                x: parent.width - 10 - 26
                                y: 0
                                width: 26
                                height: 26
                                visible: rightSat.shouldShow && rightSat.isActive

                                Rectangle {
                                    anchors.centerIn: parent
                                    width: 22
                                    height: 22
                                    radius: 11
                                    color: Theme.colors.surface
                                    opacity: barRightMouse.containsMouse ? 1.0 : 0.0
                                }

                                WifiArcIcon {
                                    anchors.centerIn: parent
                                    width: 11
                                    height: 11
                                    bars: Services.NetworkService.wifiBars
                                    activeColor: Theme.fg
                                    inactiveColor: Theme.border
                                    dotColor: Services.NetworkService.wifiBars >= 0 ? Theme.fg : Theme.fgMuted
                                }

                                MouseArea {
                                    id: barRightMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Core.ShellState.close()
                                }
                            }
                        }

                        LeftSatellite {
                            id: leftSat
                            readonly property real normalX: stageSlot.x - islandCluster.satGap - width
                            readonly property real gameX: (Config.gameMode && (leftSat.isActive || screenScope.isStageExpandedHere))
                                ? 10
                                : Math.max(10, stageSlot.x + 10)
                            property real popupAnimScale: 1.0
                            property real popupAnimOpacity: 1.0

                            x: normalX + (gameX - normalX) * screenScope.gameProgress
                            y: (Config.gameMode && leftSat.isActive) ? 34 : islandCluster.topOffset
                            width: leftSat.implicitWidth
                            height: leftSat.implicitHeight
                            scale: (Config.gameMode && leftSat.isActive) ? popupAnimScale : 1.0
                            opacity: (Config.gameMode && leftSat.isActive) ? popupAnimOpacity : 1.0
                            z: leftSat.isActive ? 4 : 2
                            maxPopupWidth: Math.min(396, Math.max(280, (screenScope.modelData.width || 1280) - 180))
                            activeOnScreen: screenScope.modeHere === "media"
                            visible: screenScope.showSatellitesHere && leftSat.shouldShow

                            onIsActiveChanged: {
                                if (Config.gameMode && isActive) {
                                    popupAnimScale = 0.97
                                    popupAnimOpacity = 0.0
                                    Qt.callLater(() => {
                                        leftSat.popupAnimScale = 1.0
                                        leftSat.popupAnimOpacity = 1.0
                                    })
                                } else {
                                    popupAnimScale = 1.0
                                    popupAnimOpacity = 1.0
                                }
                            }

                            Behavior on y {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 100 : (Config.gameMode ? 320 : 420)
                                    easing.type: Config.gameMode ? Easing.OutQuint : (Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline)
                                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                }
                            }

                            Behavior on popupAnimScale {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 90 : 320
                                    easing.type: Easing.OutQuint
                                }
                            }

                            Behavior on popupAnimOpacity {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 80 : 320
                                    easing.type: Easing.OutQuint
                                }
                            }
                        }

                        Item {
                            id: stageSlot
                            property real popupAnimScale: 1.0
                            property real popupAnimOpacity: 1.0
                            property bool _enteringGamePopup: false

                            x: (islandCluster.width - width) / 2
                            y: (Config.gameMode && screenScope.isStageExpandedHere) ? 34 : islandCluster.topOffset
                            width: stageContainer.implicitWidth
                            height: stageContainer.y + stageContainer.implicitHeight
                            scale: (Config.gameMode && screenScope.isStageExpandedHere) ? popupAnimScale : 1.0
                            opacity: (Config.gameMode && screenScope.isStageExpandedHere) ? popupAnimOpacity : 1.0
                            z: screenScope.isStageExpandedHere ? 3 : 1

                            Connections {
                                target: screenScope
                                function onIsStageExpandedHereChanged() {
                                    if (Config.gameMode && screenScope.isStageExpandedHere) {
                                        stageSlot._enteringGamePopup = true
                                        stageSlot.popupAnimScale = 0.97
                                        stageSlot.popupAnimOpacity = 0.0
                                        Qt.callLater(() => {
                                            stageSlot._enteringGamePopup = false
                                            stageSlot.popupAnimScale = 1.0
                                            stageSlot.popupAnimOpacity = 1.0
                                        })
                                    } else {
                                        stageSlot._enteringGamePopup = false
                                        stageSlot.popupAnimScale = 1.0
                                        stageSlot.popupAnimOpacity = 1.0
                                    }
                                }
                            }

                            Behavior on y {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 100 : (Config.gameMode ? 320 : 420)
                                    easing.type: Config.gameMode ? Easing.OutQuint : (Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline)
                                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                }
                            }

                            Behavior on popupAnimScale {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 90 : 320
                                    easing.type: Easing.OutQuint
                                }
                            }

                            Behavior on popupAnimOpacity {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 80 : 320
                                    easing.type: Easing.OutQuint
                                }
                            }

                            IslandSurface {
                                id: stageContainer

                                readonly property int targetW: screenScope.targetWidthFor(screenScope.stageModeHere)
                                readonly property int targetH: screenScope.targetHeightFor(screenScope.stageModeHere)

                                x: 0
                                y: screenScope.isIdleHovered ? 5 : 0
                                width: implicitWidth
                                height: implicitHeight
                                implicitWidth: (Config.gameMode && screenScope.stageModeHere === "idle")
                                    ? (screenScope.modelData.width || 1280)
                                    : Math.min(targetW, Math.max(90, (screenScope.modelData.width || 1280) - 120))
                                implicitHeight: targetH
                                topFlat: (Config.notchMode && !Config.gameMode) || (Config.gameMode && !screenScope.isStageExpandedHere)
                                swellMode: !screenScope.isStageExpandedHere
                                cornerRadius: {
                                    if (Config.gameMode && screenScope.isStageExpandedHere) return 26
                                    if (screenScope.stageModeHere === "launcher"
                                            || screenScope.stageModeHere === "powerMenu"
                                            || screenScope.stageModeHere === "wallpaperPicker"
                                            || screenScope.stageModeHere === "themePicker") return 26
                                    if (screenScope.stageModeHere === "clockWeek" || screenScope.stageModeHere === "calendar") return 24
                                    if (screenScope.stageModeHere === "toast") return Math.round(targetH / 2)
                                    if (screenScope.isStageExpandedHere) return Config.expandedRadius
                                    if (Config.gameMode) return 0
                                    return Math.round(targetH / 2)
                                }
                                elevated: screenScope.isStageExpandedHere
                                    && screenScope.stageModeHere !== "clockWeek"
                                    && screenScope.stageModeHere !== "calendar"
                                    && screenScope.stageModeHere !== "launcher"
                                    && screenScope.stageModeHere !== "powerMenu"
                                    && screenScope.stageModeHere !== "wallpaperPicker"
                                    && screenScope.stageModeHere !== "themePicker"
                                    && screenScope.stageModeHere !== "toast"
                                clip: true

                                Behavior on y {
                                    NumberAnimation {
                                        duration: !screenScope.isStageExpandedHere
                                            ? (Config.reducedMotion ? 100 : 360)
                                            : (Config.reducedMotion ? 120 : 420)
                                        easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                    }
                                }

                                Behavior on implicitWidth {
                                    enabled: !stageSlot._enteringGamePopup
                                    NumberAnimation {
                                        duration: !screenScope.isStageExpandedHere
                                            ? (Config.reducedMotion ? 100 : 360)
                                            : (Config.reducedMotion ? 120 : 420)
                                        easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                        easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                    }
                                }

                                Behavior on implicitHeight {
                                    enabled: !stageSlot._enteringGamePopup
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
                                    visible: screenScope.stageModeHere === "polkit"
                                    flow: polkitAgent.flow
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

                                WallpaperPickerView {
                                    id: wallpaperPickerView
                                    anchors.fill: parent
                                    focus: screenScope.stageModeHere === "wallpaperPicker"
                                    opacity: screenScope.stageModeHere === "wallpaperPicker" ? 1.0 : 0.0
                                    visible: opacity > 0.01
                                    enabled: screenScope.stageModeHere === "wallpaperPicker"

                                    Behavior on opacity {
                                        NumberAnimation {
                                            duration: Config.reducedMotion ? 80 : 220
                                            easing.type: Easing.OutCubic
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

                            // Anti-flicker hover/click area anchored at y: 0 covering 0..49px
                            MouseArea {
                                id: idleHoverArea
                                x: 0
                                y: 0
                                width: stageSlot.width
                                height: Config.gameMode ? stageSlot.height : Math.max(stageSlot.height, 49)
                                z: 10
                                hoverEnabled: !Config.gameMode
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
                            readonly property real gameX: (Config.gameMode && (rightSat.isActive || screenScope.isStageExpandedHere))
                                ? (islandCluster.width - 10 - width)
                                : Math.min(islandCluster.width - 10 - width, stageSlot.x + stageSlot.width - 10 - width)
                            property real popupAnimScale: 1.0
                            property real popupAnimOpacity: 1.0

                            x: normalX + (gameX - normalX) * screenScope.gameProgress
                            y: (Config.gameMode && rightSat.isActive) ? 34 : islandCluster.topOffset
                            width: rightSat.implicitWidth
                            height: rightSat.implicitHeight
                            scale: (Config.gameMode && rightSat.isActive) ? popupAnimScale : 1.0
                            opacity: (Config.gameMode && rightSat.isActive) ? popupAnimOpacity : 1.0
                            z: rightSat.isActive ? 4 : 2
                            focus: screenScope.modeHere === "controlCenter"
                            maxPopupWidth: Math.min(392, Math.max(280, (screenScope.modelData.width || 1280) - 180))
                            activeOnScreen: screenScope.modeHere === "controlCenter"
                            visible: screenScope.showSatellitesHere && rightSat.shouldShow
                            onLockRequested: root.lockRequested()

                            onIsActiveChanged: {
                                if (Config.gameMode && isActive) {
                                    popupAnimScale = 0.97
                                    popupAnimOpacity = 0.0
                                    Qt.callLater(() => {
                                        rightSat.popupAnimScale = 1.0
                                        rightSat.popupAnimOpacity = 1.0
                                    })
                                } else {
                                    popupAnimScale = 1.0
                                    popupAnimOpacity = 1.0
                                }
                            }

                            Behavior on y {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 100 : (Config.gameMode ? 320 : 420)
                                    easing.type: Config.gameMode ? Easing.OutQuint : (Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline)
                                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                                }
                            }

                            Behavior on popupAnimScale {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 90 : 320
                                    easing.type: Easing.OutQuint
                                }
                            }

                            Behavior on popupAnimOpacity {
                                NumberAnimation {
                                    duration: Config.reducedMotion ? 80 : 320
                                    easing.type: Easing.OutQuint
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
