import QtQuick
import QtQuick.Layouts
import Quickshell
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services
import "ControlCenterCatalog.js" as Catalog

FocusScope {
    id: root

    signal lockRequested()

    property real uiScale: 1.0
    property int targetWidth: Math.round(Config.ccWidth * uiScale)
    property string currentSubmenu: Core.ShellState.controlCenterSubmenu
    property string _pendingScreenshotMode: ""

    function s(px) {
        return Math.round(px * uiScale)
    }

    function sf(px) {
        return Math.max(9, Math.round(px * uiScale))
    }

    readonly property color cardColor: Theme.colors.surface
    readonly property color cardHoverColor: Theme.colors.surfaceHover
    readonly property color circleIdleColor: Theme.colors.border
    readonly property color roundBtnHoverColor: Theme.colors.surfaceHover
    readonly property color chevronBtnColor: Theme.colors.surfaceHover

    readonly property var activeModuleIds: (Core.ShellState.gameModeActive && Config.ccSeparateGameMode)
        ? Config.ccGameModeModules
        : Config.ccNormalModules
    readonly property var packedRows: Catalog.packRows(activeModuleIds)
    readonly property bool compactMode: Core.ShellState.gameModeActive && Config.ccCompactInGameMode
    readonly property int outerPad: s(14)
    readonly property int modSpacing: s(Config.ccModuleSpacing)
    readonly property int contentWidthTarget: Math.max(s(200), targetWidth - outerPad * 2)
    readonly property int pillH: s(compactMode ? 46 : 54)
    readonly property int btnSize: Math.min(s(compactMode ? 46 : 54), Math.max(s(34), Math.floor((contentWidthTarget - 4 * modSpacing) / 5)))
    readonly property int cardPad: s(compactMode ? 10 : 12)
    readonly property int sliderH: s(compactMode ? 22 : 26)
    readonly property int cardRadius: s(18)

    property int computedContentHeight: 0
    property string tooltipText: ""
    property real tooltipX: 0
    property real tooltipY: 0
    property bool tooltipVisible: false

    readonly property bool hasDocker: Catalog.containsModule(activeModuleIds, "docker")
    readonly property bool hasSysmon: Catalog.containsModule(activeModuleIds, "sysmon")
    readonly property bool hasMedia: Catalog.containsModule(activeModuleIds, "media")
    readonly property bool hasNotifications: Catalog.containsModule(activeModuleIds, "notifications")
    readonly property bool mediaKeepLoaded: root.visible && root.hasMedia

    readonly property int desiredHeight: {
        const titleH = Math.ceil(topTitle.implicitHeight)
        const base = titleH + root.modSpacing + computedContentHeight + outerPad * 2
        return Math.max(s(200), base)
    }

    function _moduleItemForId(id) {
        switch (id) {
        case "wifi": return modWifi
        case "bluetooth": return modBluetooth
        case "dnd": return modDnd
        case "gameMode": return modGameMode
        case "docker": return modDocker
        case "lock": return modLock
        case "nightLight": return modNightLight
        case "settings": return modSettings
        case "power": return modPower
        case "screenshot": return modScreenshot
        case "audio": return modAudio
        case "display": return modDisplay
        case "media": return modMedia
        case "sysmon": return modSysmon
        case "notifications": return modNotifications
        default: return null
        }
    }

    function _relayoutModules() {
        const allIds = Config._knownCcModuleIds
        for (let i = 0; i < allIds.length; i++) {
            const m = _moduleItemForId(allIds[i])
            if (m) m.visible = false
        }

        const rows = root.packedRows
        if (!rows || rows.length === 0) {
            computedContentHeight = Math.ceil(emptyLabel.implicitHeight) + s(48)
            return
        }

        const w = root.contentWidthTarget
        const gap = root.modSpacing
        let curY = 0

        for (let r = 0; r < rows.length; r++) {
            const row = rows[r]
            const items = row.items
            if (!items || items.length === 0) continue

            if (row.hasBlocks) {
                const blk = _moduleItemForId(items[0].id)
                if (!blk) continue
                blk.x = 0
                blk.y = curY
                blk.width = w
                blk.visible = true
                const blkH = Math.ceil(blk.implicitHeight)
                curY += blkH + gap
                continue
            }

            let btnCount = 0
            let pillCount = 0
            for (let c = 0; c < items.length; c++) {
                if (items[c].def.kind === "pill") pillCount++
                else btnCount++
            }

            const totalGaps = Math.max(0, items.length - 1) * gap
            const rowH = pillCount > 0 ? Math.max(root.pillH, btnCount > 0 ? root.btnSize : 0) : root.btnSize

            if (pillCount > 0) {
                const availForPills = Math.max(0, w - btnCount * root.btnSize - totalGaps)
                const basePillW = Math.floor(availForPills / pillCount)
                let rem = availForPills - basePillW * pillCount
                let curX = 0
                let pillsSeen = 0

                for (let c = 0; c < items.length; c++) {
                    const entry = items[c]
                    const modItem = _moduleItemForId(entry.id)
                    if (!modItem) continue

                    if (entry.def.kind === "pill") {
                        pillsSeen++
                        const extra = (pillsSeen === pillCount) ? rem : 0
                        const pw = basePillW + extra
                        modItem.x = curX
                        modItem.y = curY + Math.round((rowH - root.pillH) / 2)
                        modItem.width = pw
                        modItem.height = root.pillH
                        modItem.visible = true
                        curX += pw + gap
                    } else {
                        modItem.x = curX
                        modItem.y = curY + Math.round((rowH - root.btnSize) / 2)
                        modItem.width = root.btnSize
                        modItem.height = root.btnSize
                        modItem.visible = true
                        curX += root.btnSize + gap
                    }
                }
            } else {
                let curX = 0
                for (let c = 0; c < items.length; c++) {
                    const modItem = _moduleItemForId(items[c].id)
                    if (!modItem) continue
                    modItem.x = curX
                    modItem.y = curY
                    modItem.width = root.btnSize
                    modItem.height = root.btnSize
                    modItem.visible = true
                    curX += root.btnSize + gap
                }
            }

            curY += rowH + gap
        }

        computedContentHeight = curY > 0 ? (curY - gap) : 0
    }

    function showButtonTooltip(targetItem, text) {
        if (!targetItem || text === "") return
        const pt = targetItem.mapToItem(viewport, targetItem.width / 2, targetItem.height)
        tooltipText = text
        const estW = tooltipTxt.implicitWidth + s(16)
        tooltipX = Math.max(s(4), Math.min(viewport.width - estW - s(4), Math.round(pt.x - estW / 2)))
        const belowY = pt.y + s(6)
        tooltipY = (belowY + s(26) <= viewport.height) ? belowY : Math.max(s(4), pt.y - targetItem.height - s(32))
        tooltipVisible = true
    }

    function hideButtonTooltip() {
        tooltipVisible = false
    }

    function _maybeAutoClose() {
        if (Config.ccAutoCloseOnAction) {
            Core.ShellState.close()
        }
    }

    function triggerScreenshot(mode) {
        _pendingScreenshotMode = mode
        Core.ShellState.close()
        screenshotTimer.restart()
    }

    Timer {
        id: screenshotTimer
        interval: 250
        repeat: false
        onTriggered: {
            const mode = root._pendingScreenshotMode || "region"
            root._pendingScreenshotMode = ""
            Quickshell.execDetached(["sh", "-c", Services.SystemService.buildScreenshotShellCmd(mode)])
        }
    }

    // Stagger light background refreshes slightly after the 260ms open animation finishes
    Timer {
        id: openRefreshTimer
        interval: Config.reducedMotion ? 90 : 280
        repeat: false
        onTriggered: {
            if (!root.visible) return
            Services.SysMonService.active = root.hasSysmon
            if (root.hasDocker) {
                Services.DockerService.refresh()
            }
            Services.NetworkService.refresh()
            displayRefreshTimer.restart()
        }
    }

    Timer {
        id: displayRefreshTimer
        interval: 60
        repeat: false
        onTriggered: {
            if (root.visible) {
                Services.DisplayService.refreshAll()
            }
        }
    }

    Component.onCompleted: _relayoutModules()

    onPackedRowsChanged: _relayoutModules()
    onCompactModeChanged: _relayoutModules()
    onModSpacingChanged: _relayoutModules()
    onContentWidthTargetChanged: _relayoutModules()
    onUiScaleChanged: _relayoutModules()

    onVisibleChanged: {
        if (visible) {
            openRefreshTimer.restart()
        } else {
            openRefreshTimer.stop()
            displayRefreshTimer.stop()
            Services.SysMonService.active = false
            Services.BluetoothService.stopScan()
            Core.ShellState.textInputFocused = false
            tooltipVisible = false
            if (Config.ccResetSubmenuOnClose) {
                Core.ShellState.controlCenterSubmenu = ""
                currentSubmenu = ""
            }
        }
    }

    onHasSysmonChanged: {
        if (root.visible) {
            Services.SysMonService.active = root.hasSysmon
        }
    }

    onCurrentSubmenuChanged: {
        if (currentSubmenu !== "bluetooth") {
            Services.BluetoothService.stopScan()
        }
    }

    Connections {
        target: Core.ShellState
        function onControlCenterSubmenuChanged() {
            root.currentSubmenu = Core.ShellState.controlCenterSubmenu
        }
    }

    function openSubmenu(name) {
        if (currentSubmenu === name) {
            goBack()
            return
        }
        Core.ShellState.textInputFocused = false
        Core.ShellState.controlCenterSubmenu = name
        currentSubmenu = name
        if (name === "wifi") {
            Services.NetworkService.refresh()
            if (Services.NetworkService.hasWifiDevice && Services.NetworkService.wifiEnabled) {
                Services.NetworkService.scan()
            }
        } else if (name === "bluetooth") {
            if (Services.BluetoothService.available && Services.BluetoothService.powered) {
                Services.BluetoothService.startScan()
            }
        } else if (name === "display") {
            Services.DisplayService.refreshAll()
        }
    }

    function goBack() {
        Services.BluetoothService.stopScan()
        Core.ShellState.textInputFocused = false
        Core.ShellState.controlCenterSubmenu = ""
        currentSubmenu = ""
    }

    component ControlPill: Rectangle {
        id: pill
        property string icon: ""
        property bool useWifiCanvas: false
        property string title: ""
        property string subtitle: ""
        property bool active: false
        property bool submenuOpen: false
        property bool interactive: true
        signal clicked()

        height: root.pillH
        radius: Math.round(root.pillH / 2)
        antialiasing: true
        opacity: interactive ? 1.0 : 0.65
        color: (pillMouse.containsMouse && interactive) ? root.cardHoverColor : root.cardColor
        border.width: submenuOpen ? 1.5 : 0
        border.color: submenuOpen ? Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.72) : "transparent"

        Behavior on color {
            enabled: !Config.reducedMotion
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }

        Behavior on border.color {
            enabled: !Config.reducedMotion
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.s(root.compactMode ? 6 : 8)
            anchors.rightMargin: root.s(10)
            spacing: root.s(8)

            Rectangle {
                readonly property int circleSize: root.pillH - root.s(root.compactMode ? 12 : 16)
                Layout.preferredWidth: circleSize
                Layout.preferredHeight: circleSize
                radius: Math.round(circleSize / 2)
                antialiasing: true
                color: pill.active ? Theme.colors.accent : root.circleIdleColor

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !pill.useWifiCanvas
                    text: pill.icon
                    font.family: Theme.iconFontFamily
                    font.pixelSize: root.sf(root.compactMode ? 14 : 16)
                    font.italic: false
                    color: pill.active ? Theme.colors.accentFg : Theme.colors.fg
                }

                WifiArcIcon {
                    anchors.centerIn: parent
                    visible: pill.useWifiCanvas
                    width: root.s(root.compactMode ? 14 : 16)
                    height: root.s(root.compactMode ? 14 : 16)
                    bars: Services.NetworkService.wifiBars
                    activeColor: pill.active ? Theme.colors.accentFg : Theme.colors.fg
                    inactiveColor: pill.active
                        ? Qt.rgba(Theme.colors.accentFg.r, Theme.colors.accentFg.g, Theme.colors.accentFg.b, 0.28)
                        : Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.35)
                    dotColor: pill.active ? Theme.colors.accentFg : Theme.colors.fg
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: pill.title
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: root.sf(root.compactMode ? 12 : 13)
                    font.weight: Font.DemiBold
                    font.italic: false
                    color: Theme.colors.fg
                }

                Text {
                    Layout.fillWidth: true
                    text: pill.subtitle
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: root.sf(root.compactMode ? 10 : 11)
                    font.italic: false
                    color: Theme.colors.fgMuted
                }
            }
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            enabled: pill.interactive
            acceptedButtons: Qt.LeftButton
            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
            onClicked: pill.clicked()
        }
    }

    component QuickCircleButton: Rectangle {
        id: qBtn
        property string icon: ""
        property bool active: false
        property bool interactive: true
        property bool acceptRightClick: false
        property bool dimIconWhenDisabled: false
        property bool useCustomBg: false
        property color customBgColor: "transparent"
        property bool useCustomIconColor: false
        property color customIconColor: "transparent"
        property string tooltipLabel: ""
        signal clicked(int button)

        width: root.btnSize
        height: root.btnSize
        radius: Math.round(root.btnSize / 2)
        antialiasing: true
        opacity: (interactive || dimIconWhenDisabled) ? 1.0 : 0.65
        color: {
            if (useCustomBg) return customBgColor
            if (qBtn.active) return Theme.colors.accent
            if (qBtnMouse.containsMouse && qBtn.interactive) return root.roundBtnHoverColor
            return root.cardColor
        }

        Behavior on color {
            enabled: !Config.reducedMotion
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }

        Text {
            anchors.centerIn: parent
            text: qBtn.icon
            font.family: Theme.iconFontFamily
            font.pixelSize: root.sf(root.compactMode ? 16 : 18)
            font.italic: false
            opacity: (!qBtn.interactive && qBtn.dimIconWhenDisabled) ? 0.45 : 1.0
            color: {
                if (useCustomIconColor) return customIconColor
                if (qBtn.active) return Theme.colors.accentFg
                if (!qBtn.interactive && qBtn.dimIconWhenDisabled) return Theme.colors.fgMuted
                return Theme.colors.fg
            }
        }

        MouseArea {
            id: qBtnMouse
            anchors.fill: parent
            hoverEnabled: true
            preventStealing: qBtn.acceptRightClick
            acceptedButtons: qBtn.acceptRightClick ? (Qt.LeftButton | Qt.RightButton) : Qt.LeftButton
            cursorShape: qBtn.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
            onContainsMouseChanged: {
                if (qBtn.tooltipLabel !== "") {
                    if (containsMouse) {
                        root.showButtonTooltip(qBtn, qBtn.tooltipLabel)
                    } else {
                        root.hideButtonTooltip()
                    }
                }
            }
            onClicked: (mouse) => {
                if (!qBtn.interactive) return
                qBtn.clicked(mouse.button)
            }
        }
    }

    // Absorb left-clicks on empty card background; right-clicks pass to TapHandler
    MouseArea {
        anchors.fill: parent
        z: -1
        acceptedButtons: Qt.LeftButton
    }

    Item {
        id: viewport
        anchors.fill: parent
        anchors.margins: root.outerPad
        clip: true

        ColumnLayout {
            anchors.fill: parent
            spacing: root.modSpacing

            Text {
                id: topTitle
                Layout.fillWidth: true
                Layout.leftMargin: root.s(4)
                text: root.compactMode
                    ? Core.I18n.tr("Centro de Control · Juego", "Control Center · Game")
                    : Core.I18n.tr("Centro de Control", "Control Center")
                font.family: Theme.fontFamily
                font.pixelSize: root.sf(12)
                font.weight: Font.DemiBold
                font.italic: false
                color: Theme.colors.fgMuted
            }

            Flickable {
                id: mainFlick
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: root.computedContentHeight
                boundsBehavior: Flickable.StopAtBounds

                Item {
                    id: rowsContainer
                    width: root.contentWidthTarget
                    height: root.computedContentHeight

                    Text {
                        id: emptyLabel
                        anchors.centerIn: parent
                        width: parent.width
                        visible: root.packedRows.length === 0
                        horizontalAlignment: Text.AlignHCenter
                        text: Core.I18n.tr("Sin módulos activos. Configuralos en Ajustes.", "No active modules. Configure them in Settings.")
                        font.family: Theme.fontFamily
                        font.pixelSize: root.sf(12)
                        font.italic: false
                        color: Theme.colors.fgMuted
                    }

                    // --- 15 Persistent Reusable Submodules ---

                    ControlPill {
                        id: modWifi
                        visible: false
                        useWifiCanvas: true
                        title: "Wi-Fi"
                        subtitle: {
                            if (Services.NetworkService.isWifi && Services.NetworkService.connectedSsid !== "") {
                                return Services.NetworkService.connectedSsid
                            }
                            if (Services.NetworkService.isWired) return "Ethernet"
                            if (Services.NetworkService.hasWifiDevice && Services.NetworkService.wifiEnabled) return Core.I18n.tr("Activado", "On")
                            return Core.I18n.tr("Desactivado", "Off")
                        }
                        active: Services.NetworkService.connected || (Services.NetworkService.hasWifiDevice && Services.NetworkService.wifiEnabled)
                        submenuOpen: root.currentSubmenu === "wifi"
                        onClicked: root.openSubmenu("wifi")
                    }

                    ControlPill {
                        id: modBluetooth
                        visible: false
                        icon: Services.BluetoothService.icon
                        title: "Bluetooth"
                        subtitle: {
                            const raw = Services.BluetoothService.statusLabel
                            if (raw === "Desactivado") return Core.I18n.tr("Desactivado", "Off")
                            if (raw === "Activado") return Core.I18n.tr("Activado", "On")
                            if (raw === "Sin adaptador") return Core.I18n.tr("Sin adaptador", "No adapter")
                            return raw
                        }
                        active: Services.BluetoothService.powered
                        submenuOpen: root.currentSubmenu === "bluetooth"
                        onClicked: root.openSubmenu("bluetooth")
                    }

                    ControlPill {
                        id: modDnd
                        visible: false
                        icon: "󰍷"
                        title: Core.I18n.tr("No molestar", "Do Not Disturb")
                        subtitle: Services.NotificationService.dnd ? Core.I18n.tr("Activado", "On") : Core.I18n.tr("Desactivado", "Off")
                        active: Services.NotificationService.dnd
                        onClicked: {
                            Services.NotificationService.toggleDnd()
                            root._maybeAutoClose()
                        }
                    }

                    ControlPill {
                        id: modGameMode
                        visible: false
                        icon: "󰊗"
                        title: Core.I18n.tr("Modo Juego", "Game Mode")
                        subtitle: Config.gameMode ? Core.I18n.tr("Activado", "On") : Core.I18n.tr("Desactivado", "Off")
                        active: Config.gameMode
                        onClicked: {
                            Services.SystemInfo.toggleGameMode()
                            root._maybeAutoClose()
                        }
                    }

                    QuickCircleButton {
                        id: modDocker
                        visible: false
                        readonly property var svc: Services.DockerService
                        icon: "󰡨"
                        active: svc.installed && svc.active && !svc.busy
                        interactive: svc.installed && !svc.busy
                        dimIconWhenDisabled: !svc.installed
                        useCustomBg: svc.busy
                        customBgColor: Qt.rgba(Theme.colors.accent.r, Theme.colors.accent.g, Theme.colors.accent.b, 0.24)
                        useCustomIconColor: svc.busy
                        customIconColor: Theme.colors.accent
                        opacity: svc.busy ? 0.78 : 1.0
                        tooltipLabel: "Docker: " + svc.statusSubtitle
                        onTooltipLabelChanged: {
                            if (root.tooltipVisible && root.tooltipText.indexOf("Docker:") === 0) {
                                root.tooltipText = tooltipLabel
                            }
                        }
                        onClicked: {
                            Services.DockerService.toggle()
                            root._maybeAutoClose()
                        }
                    }

                    QuickCircleButton {
                        id: modLock
                        visible: false
                        icon: "󰌾"
                        onClicked: {
                            Core.ShellState.close()
                            root.lockRequested()
                        }
                    }

                    QuickCircleButton {
                        id: modNightLight
                        visible: false
                        icon: "󰖔"
                        active: Services.DisplayService.nightLightEnabled
                        interactive: Services.DisplayService.nightLightAvailable
                        onClicked: {
                            Services.DisplayService.toggleNightLight()
                            root._maybeAutoClose()
                        }
                    }

                    QuickCircleButton {
                        id: modSettings
                        visible: false
                        icon: "󰒓"
                        onClicked: {
                            if (Config.ccAutoCloseOnAction) {
                                Core.ShellState.close()
                            }
                            Core.ShellState.openSettings()
                        }
                    }

                    QuickCircleButton {
                        id: modPower
                        visible: false
                        icon: "󰐥"
                        onClicked: Core.ShellState.open("powerMenu")
                    }

                    QuickCircleButton {
                        id: modScreenshot
                        visible: false
                        icon: "󰄀"
                        acceptRightClick: true
                        onClicked: (button) => {
                            if (button === Qt.RightButton) {
                                root.triggerScreenshot("output")
                            } else {
                                root.triggerScreenshot("region")
                            }
                        }
                    }

                    Rectangle {
                        id: modAudio
                        visible: false
                        implicitHeight: soundCol.implicitHeight + root.cardPad * 2
                        height: implicitHeight
                        radius: root.cardRadius
                        antialiasing: true
                        color: root.cardColor
                        onImplicitHeightChanged: Qt.callLater(root._relayoutModules)

                        ColumnLayout {
                            id: soundCol
                            anchors.fill: parent
                            anchors.margins: root.cardPad
                            spacing: root.s(root.compactMode ? 6 : 8)

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    Layout.fillWidth: true
                                    text: Core.I18n.tr("Sonido", "Sound")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(12)
                                    font.weight: Font.DemiBold
                                    font.italic: false
                                    color: Theme.colors.fg

                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.openSubmenu("sound")
                                    }
                                }

                                Text {
                                    visible: Config.ccShowSliderPercent
                                    text: Services.AudioService.muted
                                        ? "Silencio"
                                        : (Math.round(Services.AudioService.volume * 100) + "%")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: Theme.colors.fgMuted
                                }

                                Rectangle {
                                    readonly property bool isSubOpen: root.currentSubmenu === "sound"
                                    readonly property int chevSize: root.s(24)
                                    implicitWidth: chevSize
                                    implicitHeight: chevSize
                                    radius: Math.round(chevSize / 2)
                                    antialiasing: true
                                    color: isSubOpen
                                        ? Theme.colors.accent
                                        : (soundSubMouse.containsMouse ? root.cardHoverColor : root.chevronBtnColor)

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅂"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(13)
                                        font.italic: false
                                        color: parent.isSubOpen ? Theme.colors.accentFg : Theme.colors.fg
                                    }

                                    MouseArea {
                                        id: soundSubMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.openSubmenu("sound")
                                    }
                                }
                            }

                            PillSlider {
                                Layout.fillWidth: true
                                pillHeight: root.sliderH
                                trackColor: Theme.trackBg
                                trackBorderWidth: 0
                                fillColor: Theme.colors.accent
                                fillOpacity: Services.AudioService.muted ? 0.55 : 1.0
                                minFillWidth: root.s(28)
                                iconColor: Theme.colors.accentFg
                                icon: Services.AudioService.icon
                                label: ""
                                showPercent: false
                                hasSubmenu: false
                                value: Services.AudioService.volume
                                muted: Services.AudioService.muted
                                onMoved: (v) => Services.AudioService.setVolume(v)
                                onIconClicked: Services.AudioService.toggleMute()
                            }
                        }
                    }

                    Rectangle {
                        id: modDisplay
                        visible: false
                        implicitHeight: dispCol.implicitHeight + root.cardPad * 2
                        height: implicitHeight
                        radius: root.cardRadius
                        antialiasing: true
                        color: root.cardColor
                        onImplicitHeightChanged: Qt.callLater(root._relayoutModules)

                        ColumnLayout {
                            id: dispCol
                            anchors.fill: parent
                            anchors.margins: root.cardPad
                            spacing: root.s(root.compactMode ? 6 : 8)

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: root.s(8)

                                Text {
                                    Layout.fillWidth: true
                                    text: Core.I18n.tr("Pantalla", "Display")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(12)
                                    font.weight: Font.DemiBold
                                    font.italic: false
                                    color: Theme.colors.fg

                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.openSubmenu("display")
                                    }
                                }

                                Text {
                                    visible: Services.DisplayService.brightnessAvailable && Config.ccShowSliderPercent
                                    text: Services.DisplayService.monitors.length > 1
                                        ? (Services.DisplayService.activeMonitorName + " · " + Services.DisplayService.brightnessPercent + "%")
                                        : (Services.DisplayService.brightnessPercent + "%")
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: Theme.colors.fgMuted
                                }

                                Rectangle {
                                    readonly property bool isSubOpen: root.currentSubmenu === "display"
                                    readonly property int chevSize: root.s(24)
                                    implicitWidth: chevSize
                                    implicitHeight: chevSize
                                    radius: Math.round(chevSize / 2)
                                    antialiasing: true
                                    color: isSubOpen
                                        ? Theme.colors.accent
                                        : (dispSubMouse.containsMouse ? root.cardHoverColor : root.chevronBtnColor)

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅂"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(13)
                                        font.italic: false
                                        color: parent.isSubOpen ? Theme.colors.accentFg : Theme.colors.fg
                                    }

                                    MouseArea {
                                        id: dispSubMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.openSubmenu("display")
                                    }
                                }
                            }

                            PillSlider {
                                Layout.fillWidth: true
                                pillHeight: root.sliderH
                                trackColor: Theme.trackBg
                                trackBorderWidth: 0
                                fillColor: Theme.colors.accent
                                fillOpacity: Services.DisplayService.brightnessAvailable ? 1.0 : 0.4
                                minFillWidth: root.s(28)
                                iconColor: Theme.colors.accentFg
                                icon: Services.DisplayService.brightnessAvailable
                                    ? Services.DisplayService.brightnessIcon
                                    : "󰃠"
                                label: ""
                                showPercent: false
                                hasSubmenu: false
                                enabled: Services.DisplayService.brightnessAvailable
                                opacity: Services.DisplayService.brightnessAvailable ? 1.0 : 0.55
                                value: Services.DisplayService.brightnessAvailable
                                    ? (Services.DisplayService.brightnessPercent / 100.0)
                                    : 1.0
                                onMoved: (v) => {
                                    if (Services.DisplayService.brightnessAvailable) {
                                        Services.DisplayService.setBrightness(v * 100)
                                    }
                                }
                                onIconClicked: root.openSubmenu("display")
                            }
                        }
                    }

                    Rectangle {
                        id: modMedia
                        visible: false
                        readonly property var media: Services.MediaService
                        readonly property bool hasArt: media.hasActivePlayer && media.artUrl !== ""
                        readonly property int artBoxSize: root.s(root.compactMode ? 40 : 44)

                        implicitHeight: artBoxSize + root.cardPad * 2
                        height: implicitHeight
                        radius: root.cardRadius
                        antialiasing: true
                        color: root.cardColor
                        onImplicitHeightChanged: Qt.callLater(root._relayoutModules)

                        Connections {
                            target: root
                            function onMediaKeepLoadedChanged() { miniCoverCanvas.syncArt() }
                        }

                        Connections {
                            target: Services.MediaService
                            function onArtUrlChanged() { miniCoverCanvas.syncArt() }
                            function onHasActivePlayerChanged() { miniCoverCanvas.syncArt() }
                        }

                        RowLayout {
                            id: mediaRow
                            anchors.fill: parent
                            anchors.margins: root.cardPad
                            spacing: root.s(10)

                            Item {
                                Layout.preferredWidth: modMedia.artBoxSize
                                Layout.preferredHeight: modMedia.artBoxSize
                                Layout.alignment: Qt.AlignVCenter

                                Rectangle {
                                    anchors.fill: parent
                                    radius: root.s(10)
                                    antialiasing: true
                                    color: Theme.trackBg
                                    visible: !miniCoverCanvas.visible

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰎈"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(18)
                                        font.italic: false
                                        color: modMedia.media.hasActivePlayer ? Theme.colors.accent : Theme.colors.fgMuted
                                    }
                                }

                                Image {
                                    id: miniCoverProbe
                                    visible: false
                                    source: (root.mediaKeepLoaded && modMedia.hasArt) ? modMedia.media.artUrl : ""
                                    sourceSize: Qt.size(96, 96)
                                    asynchronous: true
                                    cache: false
                                    onStatusChanged: miniCoverCanvas.syncArt()
                                    onSourceChanged: miniCoverCanvas.syncArt()
                                }

                                Canvas {
                                    id: miniCoverCanvas
                                    anchors.fill: parent
                                    antialiasing: true
                                    property string _loadedUrl: ""
                                    property bool drawn: false
                                    visible: root.mediaKeepLoaded && modMedia.hasArt && miniCoverProbe.status === Image.Ready && (drawn || isImageLoaded(modMedia.media.artUrl))

                                    function syncArt() {
                                        const url = (root.mediaKeepLoaded && modMedia.hasArt) ? modMedia.media.artUrl : ""
                                        if (_loadedUrl !== "" && _loadedUrl !== url) {
                                            unloadImage(_loadedUrl)
                                            _loadedUrl = ""
                                        }
                                        if (url === "") {
                                            drawn = false
                                            requestPaint()
                                            return
                                        }
                                        if (isImageLoaded(url)) {
                                            _loadedUrl = url
                                            requestPaint()
                                        } else {
                                            drawn = false
                                            _loadedUrl = url
                                            loadImage(url)
                                        }
                                    }

                                    Component.onCompleted: syncArt()
                                    Component.onDestruction: {
                                        if (_loadedUrl !== "") {
                                            unloadImage(_loadedUrl)
                                            _loadedUrl = ""
                                        }
                                    }
                                    onImageLoaded: requestPaint()

                                    onPaint: {
                                        const ctx = getContext("2d")
                                        ctx.clearRect(0, 0, width, height)
                                        if (!root.mediaKeepLoaded || !modMedia.hasArt || !isImageLoaded(modMedia.media.artUrl)) {
                                            drawn = false
                                            return
                                        }
                                        const r = root.s(10)
                                        ctx.save()
                                        ctx.beginPath()
                                        ctx.moveTo(r, 0)
                                        ctx.lineTo(width - r, 0)
                                        ctx.arcTo(width, 0, width, r, r)
                                        ctx.lineTo(width, height - r)
                                        ctx.arcTo(width, height, width - r, height, r)
                                        ctx.lineTo(r, height)
                                        ctx.arcTo(0, height, 0, height - r, r)
                                        ctx.lineTo(0, r)
                                        ctx.arcTo(0, 0, r, 0, r)
                                        ctx.closePath()
                                        ctx.clip()

                                        const iw = miniCoverProbe.implicitWidth > 0 ? miniCoverProbe.implicitWidth : width
                                        const ih = miniCoverProbe.implicitHeight > 0 ? miniCoverProbe.implicitHeight : height
                                        const scale = Math.max(width / iw, height / ih)
                                        const dw = iw * scale
                                        const dh = ih * scale
                                        ctx.drawImage(modMedia.media.artUrl, (width - dw) / 2, (height - dh) / 2, dw, dh)
                                        ctx.restore()
                                        drawn = true
                                    }
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    text: modMedia.media.hasActivePlayer
                                        ? (modMedia.media.title || Core.I18n.tr("Reproduciendo", "Playing"))
                                        : Core.I18n.tr("Sin reproducción activa", "No active playback")
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(12)
                                    font.weight: Font.DemiBold
                                    font.italic: false
                                    color: Theme.colors.fg
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: modMedia.media.hasActivePlayer && modMedia.media.artist !== ""
                                    text: modMedia.media.artist
                                    textFormat: Text.PlainText
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.italic: false
                                    color: Theme.colors.fgMuted
                                }
                            }

                            RowLayout {
                                visible: modMedia.media.hasActivePlayer
                                Layout.alignment: Qt.AlignVCenter
                                spacing: root.s(4)

                                Rectangle {
                                    readonly property int sz: root.s(26)
                                    Layout.preferredWidth: sz
                                    Layout.preferredHeight: sz
                                    radius: Math.round(sz / 2)
                                    antialiasing: true
                                    color: prevMouse.containsMouse ? root.cardHoverColor : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰒮"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(14)
                                        font.italic: false
                                        color: Theme.colors.fg
                                    }

                                    MouseArea {
                                        id: prevMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: modMedia.media.previous()
                                    }
                                }

                                Rectangle {
                                    readonly property int sz: root.s(30)
                                    Layout.preferredWidth: sz
                                    Layout.preferredHeight: sz
                                    radius: Math.round(sz / 2)
                                    antialiasing: true
                                    color: Theme.colors.accent

                                    Text {
                                        anchors.centerIn: parent
                                        text: modMedia.media.isPlaying ? "󰏤" : "󰐊"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(14)
                                        font.italic: false
                                        color: Theme.colors.accentFg
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: modMedia.media.togglePlayPause()
                                    }
                                }

                                Rectangle {
                                    readonly property int sz: root.s(26)
                                    Layout.preferredWidth: sz
                                    Layout.preferredHeight: sz
                                    radius: Math.round(sz / 2)
                                    antialiasing: true
                                    color: nextMouse.containsMouse ? root.cardHoverColor : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰒭"
                                        font.family: Theme.iconFontFamily
                                        font.pixelSize: root.sf(14)
                                        font.italic: false
                                        color: Theme.colors.fg
                                    }

                                    MouseArea {
                                        id: nextMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.LeftButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: modMedia.media.next()
                                    }
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: modSysmon
                        visible: false
                        readonly property var sysMon: Services.SysMonService
                        implicitHeight: sysCol.implicitHeight + root.cardPad * 2
                        height: implicitHeight
                        radius: root.cardRadius
                        antialiasing: true
                        color: root.cardColor
                        onImplicitHeightChanged: Qt.callLater(root._relayoutModules)

                        ColumnLayout {
                            id: sysCol
                            anchors.fill: parent
                            anchors.margins: root.cardPad
                            spacing: root.s(root.compactMode ? 6 : 8)

                            Text {
                                Layout.fillWidth: true
                                text: Core.I18n.tr("Rendimiento", "Performance")
                                font.family: Theme.fontFamily
                                font.pixelSize: root.sf(12)
                                font.weight: Font.DemiBold
                                font.italic: false
                                color: Theme.colors.fg
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: root.s(8)

                                Text {
                                    Layout.preferredWidth: root.s(30)
                                    text: "CPU"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: Theme.colors.fgMuted
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: Math.max(4, root.s(6))
                                    radius: height / 2
                                    antialiasing: true
                                    color: Theme.trackBg
                                    clip: true

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: Math.round(parent.width * Math.max(0, Math.min(1, modSysmon.sysMon.cpuPercent / 100.0)))
                                        radius: height / 2
                                        antialiasing: true
                                        color: modSysmon.sysMon.cpuPercent > 85 ? Theme.colors.urgent : Theme.colors.accent

                                        Behavior on width {
                                            enabled: !Config.reducedMotion
                                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }

                                Text {
                                    Layout.preferredWidth: root.s(36)
                                    horizontalAlignment: Text.AlignRight
                                    text: Math.round(modSysmon.sysMon.cpuPercent) + "%"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.weight: Font.DemiBold
                                    font.italic: false
                                    color: modSysmon.sysMon.cpuPercent > 85 ? Theme.colors.urgent : Theme.colors.fg
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: root.s(8)

                                Text {
                                    Layout.preferredWidth: root.s(30)
                                    text: "RAM"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.weight: Font.Medium
                                    font.italic: false
                                    color: Theme.colors.fgMuted
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: Math.max(4, root.s(6))
                                    radius: height / 2
                                    antialiasing: true
                                    color: Theme.trackBg
                                    clip: true

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: Math.round(parent.width * Math.max(0, Math.min(1, modSysmon.sysMon.ramPercent / 100.0)))
                                        radius: height / 2
                                        antialiasing: true
                                        color: modSysmon.sysMon.ramPercent > 85 ? Theme.colors.urgent : Theme.colors.accent

                                        Behavior on width {
                                            enabled: !Config.reducedMotion
                                            NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                                        }
                                    }
                                }

                                Text {
                                    horizontalAlignment: Text.AlignRight
                                    text: modSysmon.sysMon.ramTotalGb > 0
                                        ? (modSysmon.sysMon.ramUsedGb.toFixed(1) + "/" + modSysmon.sysMon.ramTotalGb.toFixed(1) + " GB · " + Math.round(modSysmon.sysMon.ramPercent) + "%")
                                        : "0%"
                                    font.family: Theme.fontFamily
                                    font.pixelSize: root.sf(11)
                                    font.weight: Font.DemiBold
                                    font.italic: false
                                    color: modSysmon.sysMon.ramPercent > 85 ? Theme.colors.urgent : Theme.colors.fg
                                }
                            }
                        }
                    }

                    Rectangle {
                        id: modNotifications
                        visible: false
                        implicitHeight: root.s(root.compactMode ? 128 : 152)
                        height: implicitHeight
                        radius: root.cardRadius
                        antialiasing: true
                        color: root.cardColor
                        onImplicitHeightChanged: Qt.callLater(root._relayoutModules)

                        NotificationList {
                            anchors.fill: parent
                            anchors.margins: root.cardPad
                        }
                    }
                }
            }
        }

        // Software-safe floating tooltip for round buttons (e.g. Docker status)
        Rectangle {
            visible: root.tooltipVisible
            x: root.tooltipX
            y: root.tooltipY
            z: 80
            width: tooltipTxt.implicitWidth + root.s(16)
            height: root.s(24)
            radius: root.s(8)
            antialiasing: true
            color: Theme.colors.surfaceHover
            border.width: 1
            border.color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)

            Text {
                id: tooltipTxt
                anchors.centerIn: parent
                text: root.tooltipText
                font.family: Theme.fontFamily
                font.pixelSize: root.sf(11)
                font.weight: Font.Medium
                font.italic: false
                color: Theme.colors.fg
            }
        }
    }
}
