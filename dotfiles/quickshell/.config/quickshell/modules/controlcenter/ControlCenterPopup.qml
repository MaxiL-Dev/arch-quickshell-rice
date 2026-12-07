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

    property string currentSubmenu: Core.ShellState.controlCenterSubmenu
    property string _loadedSubmenu: currentSubmenu
    property string _pendingScreenshotMode: ""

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
    readonly property int modSpacing: Config.ccModuleSpacing
    readonly property int pillH: compactMode ? 46 : 54
    readonly property int btnSize: Math.min(compactMode ? 46 : 54, Math.max(36, Math.floor((viewport.width - 4 * modSpacing) / 5)))
    readonly property int cardPad: compactMode ? 10 : 12
    readonly property int sliderH: compactMode ? 22 : 26

    property string tooltipText: ""
    property real tooltipX: 0
    property real tooltipY: 0
    property bool tooltipVisible: false

    function showButtonTooltip(targetItem, text) {
        if (!targetItem || text === "") return
        const pt = targetItem.mapToItem(viewport, targetItem.width / 2, targetItem.height)
        tooltipText = text
        const estW = tooltipTxt.implicitWidth + 16
        tooltipX = Math.max(4, Math.min(viewport.width - estW - 4, Math.round(pt.x - estW / 2)))
        const belowY = pt.y + 6
        tooltipY = (belowY + 26 <= viewport.height) ? belowY : Math.max(4, pt.y - targetItem.height - 32)
        tooltipVisible = true
    }

    function hideButtonTooltip() {
        tooltipVisible = false
    }

    readonly property bool hasDocker: Catalog.containsModule(activeModuleIds, "docker")
    readonly property bool hasSysmon: Catalog.containsModule(activeModuleIds, "sysmon")
    readonly property bool hasMedia: Catalog.containsModule(activeModuleIds, "media")
    readonly property bool hasNotifications: Catalog.containsModule(activeModuleIds, "notifications")
    readonly property bool mediaKeepLoaded: root.visible && root.currentSubmenu === "" && root.hasMedia

    readonly property int desiredHeight: {
        if (currentSubmenu !== "") return 494
        const contentH = Math.ceil(rowsCol.implicitHeight)
        const titleH = Math.ceil(topTitle.implicitHeight)
        const base = titleH + root.modSpacing + contentH + 28
        return Math.max(200, base)
    }

    function _syncActiveMonitors() {
        const mainOpen = root.visible && root.currentSubmenu === ""
        Services.SysMonService.active = mainOpen && root.hasSysmon
        if (mainOpen && root.hasDocker) {
            Services.DockerService.refresh()
        }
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
            Quickshell.execDetached(["hyprshot", "-m", mode, "--clipboard-only"])
        }
    }

    Component.onCompleted: _syncActiveMonitors()

    onVisibleChanged: {
        if (visible) {
            Services.NetworkService.refresh()
            Services.DisplayService.refreshAll()
            _syncActiveMonitors()
        } else {
            Services.SysMonService.active = false
            Services.BluetoothService.stopScan()
            Core.ShellState.textInputFocused = false
            if (Config.ccResetSubmenuOnClose) {
                Core.ShellState.controlCenterSubmenu = ""
                currentSubmenu = ""
            }
        }
    }

    onHasSysmonChanged: _syncActiveMonitors()
    onHasDockerChanged: _syncActiveMonitors()

    onCurrentSubmenuChanged: {
        if (currentSubmenu !== "bluetooth") {
            Services.BluetoothService.stopScan()
        }
        if (currentSubmenu !== "") {
            _loadedSubmenu = currentSubmenu
        } else if (!subPage.visible) {
            _loadedSubmenu = ""
        }
        _syncActiveMonitors()
    }

    Connections {
        target: Core.ShellState
        function onControlCenterSubmenuChanged() {
            root.currentSubmenu = Core.ShellState.controlCenterSubmenu
        }
    }

    function openSubmenu(name) {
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

    function focusInput() {
        if (subLoader.item && typeof subLoader.item.focusInput === "function") {
            subLoader.item.focusInput()
        }
    }

    function submenuTitle(name) {
        switch (name) {
        case "wifi": return "Wi-Fi"
        case "bluetooth": return "Bluetooth"
        case "sound": return "Sonido"
        case "display": return "Pantalla"
        default: return "Centro de Control"
        }
    }

    component ControlPill: Rectangle {
        id: pill
        property string icon: ""
        property bool useWifiCanvas: false
        property string title: ""
        property string subtitle: ""
        property bool active: false
        property bool interactive: true
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: root.pillH
        radius: Math.round(root.pillH / 2)
        opacity: interactive ? 1.0 : 0.65
        color: (pillMouse.containsMouse && interactive) ? root.cardHoverColor : root.cardColor

        Behavior on color {
            enabled: !Config.reducedMotion
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: root.compactMode ? 6 : 8
            anchors.rightMargin: 10
            spacing: 8

            Rectangle {
                readonly property int circleSize: root.pillH - (root.compactMode ? 12 : 16)
                Layout.preferredWidth: circleSize
                Layout.preferredHeight: circleSize
                radius: Math.round(circleSize / 2)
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
                    font.pixelSize: root.compactMode ? 14 : 16
                    font.italic: false
                    color: pill.active ? Theme.colors.accentFg : Theme.colors.fg
                }

                WifiArcIcon {
                    anchors.centerIn: parent
                    visible: pill.useWifiCanvas
                    width: root.compactMode ? 14 : 16
                    height: root.compactMode ? 14 : 16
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
                    font.pixelSize: root.compactMode ? 12 : 13
                    font.weight: Font.DemiBold
                    font.italic: false
                    color: Theme.colors.fg
                }

                Text {
                    Layout.fillWidth: true
                    text: pill.subtitle
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: root.compactMode ? 10 : 11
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

        implicitWidth: root.btnSize
        implicitHeight: root.btnSize
        width: root.btnSize
        height: root.btnSize
        Layout.preferredWidth: root.btnSize
        Layout.preferredHeight: root.btnSize
        Layout.minimumWidth: root.btnSize
        Layout.maximumWidth: root.btnSize
        Layout.minimumHeight: root.btnSize
        Layout.maximumHeight: root.btnSize
        radius: Math.round(root.btnSize / 2)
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
            font.pixelSize: root.compactMode ? 16 : 18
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
        anchors.margins: 14
        clip: true

        // Main OLED Control Center view
        Item {
            id: mainPage
            width: viewport.width
            height: viewport.height
            x: root.currentSubmenu === "" ? 0 : -28
            opacity: root.currentSubmenu === "" ? 1.0 : 0.0
            visible: opacity > 0.01
            enabled: root.currentSubmenu === ""

            Behavior on x {
                enabled: !Config.reducedMotion
                NumberAnimation {
                    duration: 360
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                }
            }

            Behavior on opacity {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: root.modSpacing

                Text {
                    id: topTitle
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    text: root.compactMode ? "Centro de Control · Juego" : "Centro de Control"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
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
                    contentHeight: rowsCol.implicitHeight
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: rowsCol
                        width: mainFlick.width
                        spacing: root.modSpacing

                        Text {
                            Layout.fillWidth: true
                            Layout.topMargin: 24
                            Layout.bottomMargin: 24
                            visible: root.packedRows.length === 0
                            horizontalAlignment: Text.AlignHCenter
                            text: "Sin módulos activos. Configuralos en Ajustes."
                            font.family: Theme.fontFamily
                            font.pixelSize: 12
                            font.italic: false
                            color: Theme.colors.fgMuted
                        }

                        Repeater {
                            model: root.packedRows

                            RowLayout {
                                id: packedRow
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: root.modSpacing

                                Repeater {
                                    model: packedRow.modelData.items

                                    Loader {
                                        id: modLoader
                                        required property var modelData
                                        readonly property var modDef: modelData.def
                                        readonly property bool isBtn: modDef.kind === "button"

                                        Layout.fillWidth: modDef.kind === "pill" || modDef.kind === "block"
                                        Layout.preferredWidth: isBtn ? root.btnSize : -1
                                        Layout.minimumWidth: isBtn ? root.btnSize : -1
                                        Layout.maximumWidth: isBtn ? root.btnSize : -1
                                        Layout.preferredHeight: isBtn
                                            ? root.btnSize
                                            : (item && item.implicitHeight > 0 ? item.implicitHeight : (modDef.kind === "block" ? 80 : root.pillH))
                                        Layout.minimumHeight: isBtn ? root.btnSize : 0
                                        Layout.maximumHeight: isBtn ? root.btnSize : 10000

                                        sourceComponent: {
                                            switch (modDef.id) {
                                            case "wifi": return compWifi
                                            case "bluetooth": return compBluetooth
                                            case "dnd": return compDnd
                                            case "gameMode": return compGameMode
                                            case "docker": return compDocker
                                            case "lock": return compLock
                                            case "nightLight": return compNightLight
                                            case "settings": return compSettings
                                            case "power": return compPower
                                            case "screenshot": return compScreenshot
                                            case "audio": return compAudio
                                            case "display": return compDisplay
                                            case "media": return compMedia
                                            case "sysmon": return compSysmon
                                            case "notifications": return compNotifications
                                            default: return null
                                            }
                                        }
                                    }
                                }

                                // Trailing spacer for button-only partial rows so circular buttons stay round
                                Item {
                                    visible: !packedRow.modelData.hasPills && !packedRow.modelData.hasBlocks
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }
            }
        }

        // Submenu view (subtle horizontal slide + fade)
        FocusScope {
            id: subPage
            width: viewport.width
            height: viewport.height
            x: root.currentSubmenu !== "" ? 0 : 28
            opacity: root.currentSubmenu !== "" ? 1.0 : 0.0
            visible: opacity > 0.01
            enabled: root.currentSubmenu !== ""
            focus: root.currentSubmenu !== ""

            onVisibleChanged: {
                if (!visible && root.currentSubmenu === "") {
                    root._loadedSubmenu = ""
                }
            }

            Behavior on x {
                enabled: !Config.reducedMotion
                NumberAnimation {
                    duration: 360
                    easing.type: Easing.BezierSpline
                    easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
                }
            }

            Behavior on opacity {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: 240; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 10

                // Generic drill-down header (hidden for submenus that provide their own OLED header)
                RowLayout {
                    Layout.fillWidth: true
                    visible: root.currentSubmenu !== ""
                        && root.currentSubmenu !== "wifi"
                        && root.currentSubmenu !== "bluetooth"
                        && root.currentSubmenu !== "sound"
                        && root.currentSubmenu !== "display"
                    spacing: 8

                    Rectangle {
                        implicitWidth: backRow.implicitWidth + 16
                        implicitHeight: 30
                        radius: 15
                        color: backMouse.containsMouse ? Theme.colors.surfaceHover : Theme.colors.surface

                        RowLayout {
                            id: backRow
                            anchors.centerIn: parent
                            spacing: 4

                            Text {
                                text: "󰅁"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.italic: false
                                color: Theme.colors.accent
                            }

                            Text {
                                text: "Volver"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.bold: true
                                font.italic: false
                                color: Theme.colors.fg
                            }
                        }

                        MouseArea {
                            id: backMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.goBack()
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        text: root.submenuTitle(root.currentSubmenu)
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLg
                        font.bold: true
                        font.italic: false
                        color: Theme.colors.fg
                    }
                }

                Loader {
                    id: subLoader
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    focus: true
                    onLoaded: root.focusInput()
                    source: {
                        switch (root._loadedSubmenu) {
                        case "wifi": return "WifiSubmenu.qml"
                        case "bluetooth": return "BluetoothSubmenu.qml"
                        case "sound": return "SoundSubmenu.qml"
                        case "display": return "DisplaySubmenu.qml"
                        default: return ""
                        }
                    }
                }

                Connections {
                    target: subLoader.item
                    ignoreUnknownSignals: true
                    function onBackRequested() {
                        root.goBack()
                    }
                }
            }
        }

        // Software-safe floating tooltip for round buttons (e.g. Docker status)
        Rectangle {
            visible: root.tooltipVisible && root.currentSubmenu === ""
            x: root.tooltipX
            y: root.tooltipY
            z: 80
            width: tooltipTxt.implicitWidth + 16
            height: 24
            radius: 8
            color: Theme.colors.surfaceHover
            border.width: 1
            border.color: Qt.rgba(Theme.colors.fg.r, Theme.colors.fg.g, Theme.colors.fg.b, 0.14)

            Text {
                id: tooltipTxt
                anchors.centerIn: parent
                text: root.tooltipText
                font.family: Theme.fontFamily
                font.pixelSize: 11
                font.weight: Font.Medium
                font.italic: false
                color: Theme.colors.fg
            }
        }
    }

    // --- 15 Submodule Components ---

    Component {
        id: compWifi
        ControlPill {
            useWifiCanvas: true
            title: "Wi-Fi"
            subtitle: {
                if (Services.NetworkService.isWifi && Services.NetworkService.connectedSsid !== "") {
                    return Services.NetworkService.connectedSsid
                }
                if (Services.NetworkService.isWired) return "Ethernet"
                if (Services.NetworkService.hasWifiDevice && Services.NetworkService.wifiEnabled) return "Activado"
                return "Desactivado"
            }
            active: Services.NetworkService.connected || (Services.NetworkService.hasWifiDevice && Services.NetworkService.wifiEnabled)
            onClicked: root.openSubmenu("wifi")
        }
    }

    Component {
        id: compBluetooth
        ControlPill {
            icon: Services.BluetoothService.icon
            title: "Bluetooth"
            subtitle: Services.BluetoothService.statusLabel
            active: Services.BluetoothService.powered
            onClicked: root.openSubmenu("bluetooth")
        }
    }

    Component {
        id: compDnd
        ControlPill {
            icon: "󰍷"
            title: "No molestar"
            subtitle: Services.NotificationService.dnd ? "Activado" : "Desactivado"
            active: Services.NotificationService.dnd
            onClicked: {
                Services.NotificationService.toggleDnd()
                root._maybeAutoClose()
            }
        }
    }

    Component {
        id: compGameMode
        ControlPill {
            icon: "󰊗"
            title: "Modo Juego"
            subtitle: Config.gameMode ? "Activado" : "Desactivado"
            active: Config.gameMode
            onClicked: {
                Services.SystemInfo.toggleGameMode()
                root._maybeAutoClose()
            }
        }
    }

    Component {
        id: compDocker
        QuickCircleButton {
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
    }

    Component {
        id: compLock
        QuickCircleButton {
            icon: "󰌾"
            onClicked: {
                Core.ShellState.close()
                root.lockRequested()
            }
        }
    }

    Component {
        id: compNightLight
        QuickCircleButton {
            icon: "󰖔"
            active: Services.DisplayService.nightLightEnabled
            interactive: Services.DisplayService.nightLightAvailable
            onClicked: {
                Services.DisplayService.toggleNightLight()
                root._maybeAutoClose()
            }
        }
    }

    Component {
        id: compSettings
        QuickCircleButton {
            icon: "󰒓"
            onClicked: {
                if (Config.ccAutoCloseOnAction) {
                    Core.ShellState.close()
                }
                Core.ShellState.openSettings()
            }
        }
    }

    Component {
        id: compPower
        QuickCircleButton {
            icon: "󰐥"
            onClicked: Core.ShellState.open("powerMenu")
        }
    }

    Component {
        id: compScreenshot
        QuickCircleButton {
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
    }

    Component {
        id: compAudio
        Rectangle {
            implicitHeight: soundCol.implicitHeight + root.cardPad * 2
            radius: 18
            color: root.cardColor

            ColumnLayout {
                id: soundCol
                anchors.fill: parent
                anchors.margins: root.cardPad
                spacing: root.compactMode ? 6 : 8

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: "Sonido"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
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
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.colors.fgMuted
                    }

                    Rectangle {
                        implicitWidth: 24
                        implicitHeight: 24
                        radius: 12
                        color: soundSubMouse.containsMouse ? root.cardHoverColor : root.chevronBtnColor

                        Text {
                            anchors.centerIn: parent
                            text: "󰅂"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 13
                            font.italic: false
                            color: Theme.colors.fg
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
                    minFillWidth: 28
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
    }

    Component {
        id: compDisplay
        Rectangle {
            implicitHeight: dispCol.implicitHeight + root.cardPad * 2
            radius: 18
            color: root.cardColor

            ColumnLayout {
                id: dispCol
                anchors.fill: parent
                anchors.margins: root.cardPad
                spacing: root.compactMode ? 6 : 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: "Pantalla"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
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
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.colors.fgMuted
                    }

                    Rectangle {
                        implicitWidth: 24
                        implicitHeight: 24
                        radius: 12
                        color: dispSubMouse.containsMouse ? root.cardHoverColor : root.chevronBtnColor

                        Text {
                            anchors.centerIn: parent
                            text: "󰅂"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 13
                            font.italic: false
                            color: Theme.colors.fg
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
                    minFillWidth: 28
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
    }

    Component {
        id: compMedia
        Rectangle {
            id: mediaCard
            readonly property var media: Services.MediaService
            readonly property bool hasArt: media.hasActivePlayer && media.artUrl !== ""
            readonly property int artBoxSize: root.compactMode ? 40 : 44

            implicitHeight: mediaRow.implicitHeight + root.cardPad * 2
            radius: 18
            color: root.cardColor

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
                spacing: 10

                // Software-safe rounded cover art
                Item {
                    Layout.preferredWidth: mediaCard.artBoxSize
                    Layout.preferredHeight: mediaCard.artBoxSize
                    Layout.alignment: Qt.AlignVCenter

                    Rectangle {
                        anchors.fill: parent
                        radius: 10
                        color: Theme.trackBg
                        visible: !miniCoverCanvas.visible

                        Text {
                            anchors.centerIn: parent
                            text: "󰎈"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 18
                            font.italic: false
                            color: mediaCard.media.hasActivePlayer ? Theme.colors.accent : Theme.colors.fgMuted
                        }
                    }

                    Image {
                        id: miniCoverProbe
                        visible: false
                        source: (root.mediaKeepLoaded && mediaCard.hasArt) ? mediaCard.media.artUrl : ""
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
                        visible: root.mediaKeepLoaded && mediaCard.hasArt && miniCoverProbe.status === Image.Ready && (drawn || isImageLoaded(mediaCard.media.artUrl))

                        function syncArt() {
                            const url = (root.mediaKeepLoaded && mediaCard.hasArt) ? mediaCard.media.artUrl : ""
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
                            if (!root.mediaKeepLoaded || !mediaCard.hasArt || !isImageLoaded(mediaCard.media.artUrl)) {
                                drawn = false
                                return
                            }
                            const r = 10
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
                            ctx.drawImage(mediaCard.media.artUrl, (width - dw) / 2, (height - dh) / 2, dw, dh)
                            ctx.restore()
                            drawn = true
                        }
                    }
                }

                // Title + artist
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: mediaCard.media.hasActivePlayer
                            ? (mediaCard.media.title || "Reproduciendo")
                            : "Sin reproducción activa"
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        font.italic: false
                        color: Theme.colors.fg
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: mediaCard.media.hasActivePlayer && mediaCard.media.artist !== ""
                        text: mediaCard.media.artist
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.italic: false
                        color: Theme.colors.fgMuted
                    }
                }

                // Controls (prev / play-pause / next)
                RowLayout {
                    visible: mediaCard.media.hasActivePlayer
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 4

                    Rectangle {
                        Layout.preferredWidth: 26
                        Layout.preferredHeight: 26
                        radius: 13
                        color: prevMouse.containsMouse ? root.cardHoverColor : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰒮"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 14
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        MouseArea {
                            id: prevMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mediaCard.media.previous()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 30
                        Layout.preferredHeight: 30
                        radius: 15
                        color: Theme.colors.accent

                        Text {
                            anchors.centerIn: parent
                            text: mediaCard.media.isPlaying ? "󰏤" : "󰐊"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 14
                            font.italic: false
                            color: Theme.colors.accentFg
                        }

                        MouseArea {
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mediaCard.media.togglePlayPause()
                        }
                    }

                    Rectangle {
                        Layout.preferredWidth: 26
                        Layout.preferredHeight: 26
                        radius: 13
                        color: nextMouse.containsMouse ? root.cardHoverColor : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰒭"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 14
                            font.italic: false
                            color: Theme.colors.fg
                        }

                        MouseArea {
                            id: nextMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mediaCard.media.next()
                        }
                    }
                }
            }
        }
    }

    Component {
        id: compSysmon
        Rectangle {
            readonly property var sysMon: Services.SysMonService
            implicitHeight: sysCol.implicitHeight + root.cardPad * 2
            radius: 18
            color: root.cardColor

            ColumnLayout {
                id: sysCol
                anchors.fill: parent
                anchors.margins: root.cardPad
                spacing: root.compactMode ? 6 : 8

                Text {
                    Layout.fillWidth: true
                    text: "Rendimiento"
                    font.family: Theme.fontFamily
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    font.italic: false
                    color: Theme.colors.fg
                }

                // CPU row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.preferredWidth: 30
                        text: "CPU"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.colors.fgMuted
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 6
                        radius: 3
                        color: Theme.trackBg
                        clip: true

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.round(parent.width * Math.max(0, Math.min(1, sysMon.cpuPercent / 100.0)))
                            radius: 3
                            color: sysMon.cpuPercent > 85 ? Theme.colors.urgent : Theme.colors.accent

                            Behavior on width {
                                enabled: !Config.reducedMotion
                                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    Text {
                        Layout.preferredWidth: 36
                        horizontalAlignment: Text.AlignRight
                        text: Math.round(sysMon.cpuPercent) + "%"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.italic: false
                        color: sysMon.cpuPercent > 85 ? Theme.colors.urgent : Theme.colors.fg
                    }
                }

                // RAM row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.preferredWidth: 30
                        text: "RAM"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        font.italic: false
                        color: Theme.colors.fgMuted
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 6
                        radius: 3
                        color: Theme.trackBg
                        clip: true

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.round(parent.width * Math.max(0, Math.min(1, sysMon.ramPercent / 100.0)))
                            radius: 3
                            color: sysMon.ramPercent > 85 ? Theme.colors.urgent : Theme.colors.accent

                            Behavior on width {
                                enabled: !Config.reducedMotion
                                NumberAnimation { duration: 220; easing.type: Easing.OutCubic }
                            }
                        }
                    }

                    Text {
                        horizontalAlignment: Text.AlignRight
                        text: sysMon.ramTotalGb > 0
                            ? (sysMon.ramUsedGb.toFixed(1) + "/" + sysMon.ramTotalGb.toFixed(1) + " GB · " + Math.round(sysMon.ramPercent) + "%")
                            : "0%"
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.italic: false
                        color: sysMon.ramPercent > 85 ? Theme.colors.urgent : Theme.colors.fg
                    }
                }
            }
        }
    }

    Component {
        id: compNotifications
        Rectangle {
            implicitHeight: root.compactMode ? 128 : 152
            radius: 18
            color: root.cardColor

            NotificationList {
                anchors.fill: parent
                anchors.margins: root.cardPad
            }
        }
    }
}
