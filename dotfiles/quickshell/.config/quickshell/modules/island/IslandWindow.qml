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
                && !isExpandedHere
                && Core.ShellState.activeMode === "idle"
                && idleHoverArea.containsMouse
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
                    return 296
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
                    return isIdleHovered ? 112 : Config.collapsedWidth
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
                    return 274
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
                    return isIdleHovered ? 44 : Config.collapsedHeight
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
                    ? 0
                    : (Config.collapsedHeight + (Config.notchMode ? 0 : Config.edgeGap))

                implicitHeight: (screenScope.isExpandedHere || islandCluster.height > 54)
                    ? Math.min((screenScope.modelData.height || 900) - 24, 580)
                    : ((Config.notchMode ? 0 : Config.edgeGap) + 60)

                color: "transparent"
                WlrLayershell.layer: (Core.ShellState.isInteractive || Core.ShellState.needsKeyboardFocus)
                    ? WlrLayer.Overlay
                    : WlrLayer.Top
                WlrLayershell.keyboardFocus: (screenScope.isActiveScreen && Core.ShellState.needsKeyboardFocus)
                    ? WlrKeyboardFocus.Exclusive
                    : WlrKeyboardFocus.None

                mask: Region {
                    item: clusterHitRegion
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
                        id: clusterHitRegion
                        x: islandCluster.x - 12
                        y: islandCluster.y
                        width: islandCluster.width + 24
                        height: Math.max(islandCluster.height, 56)
                    }

                    RowLayout {
                        id: islandCluster
                        anchors.top: parent.top
                        anchors.topMargin: Config.notchMode ? 0 : Config.edgeGap
                        anchors.horizontalCenter: parent.horizontalCenter
                        clip: false
                        spacing: screenScope.isIdleHovered ? 12 : 8

                        Behavior on spacing {
                            NumberAnimation {
                                duration: Config.reducedMotion ? 100 : 360
                                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                            }
                        }

                        LeftSatellite {
                            id: leftSat
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: leftSat.implicitWidth
                            Layout.preferredHeight: leftSat.implicitHeight
                            maxPopupWidth: Math.min(396, Math.max(280, (screenScope.modelData.width || 1280) - 180))
                            activeOnScreen: screenScope.modeHere === "media"
                            visible: screenScope.showSatellitesHere && leftSat.shouldShow
                        }

                        Item {
                            id: stageSlot
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: stageContainer.implicitWidth
                            Layout.preferredHeight: stageContainer.y + stageContainer.implicitHeight

                            IslandSurface {
                                id: stageContainer

                                readonly property int targetW: screenScope.targetWidthFor(screenScope.stageModeHere)
                                readonly property int targetH: screenScope.targetHeightFor(screenScope.stageModeHere)

                                x: 0
                                y: screenScope.isIdleHovered ? 5 : 0
                                width: implicitWidth
                                height: implicitHeight
                                implicitWidth: Math.min(targetW, Math.max(90, (screenScope.modelData.width || 1280) - 120))
                                implicitHeight: targetH
                                topFlat: Config.notchMode
                                swellMode: !screenScope.isStageExpandedHere
                                cornerRadius: {
                                    if (screenScope.stageModeHere === "launcher"
                                            || screenScope.stageModeHere === "powerMenu"
                                            || screenScope.stageModeHere === "wallpaperPicker"
                                            || screenScope.stageModeHere === "themePicker") return 26
                                    if (screenScope.stageModeHere === "clockWeek" || screenScope.stageModeHere === "calendar") return 24
                                    if (screenScope.stageModeHere === "toast") return Math.round(targetH / 2)
                                    if (screenScope.isStageExpandedHere) return Config.expandedRadius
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
                                height: Math.max(stageSlot.height, 49)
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
                            Layout.alignment: Qt.AlignTop
                            Layout.preferredWidth: rightSat.implicitWidth
                            Layout.preferredHeight: rightSat.implicitHeight
                            focus: screenScope.modeHere === "controlCenter"
                            maxPopupWidth: Math.min(392, Math.max(280, (screenScope.modelData.width || 1280) - 180))
                            activeOnScreen: screenScope.modeHere === "controlCenter"
                            visible: screenScope.showSatellitesHere && rightSat.shouldShow
                            onLockRequested: root.lockRequested()
                        }
                    }
                }
            }
        }
    }
}
