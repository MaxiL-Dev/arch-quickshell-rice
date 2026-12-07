import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

FocusScope {
    id: root

    signal lockRequested()

    property string currentSubmenu: Core.ShellState.controlCenterSubmenu
    property string _loadedSubmenu: currentSubmenu

    readonly property color cardColor: Theme.surface
    readonly property color cardHoverColor: Theme.surfaceHover
    readonly property color circleIdleColor: Theme.border
    readonly property color roundBtnHoverColor: Theme.surfaceHover
    readonly property color chevronBtnColor: Theme.surfaceHover

    onVisibleChanged: {
        if (visible) {
            Services.NetworkService.refresh()
            Services.DisplayService.refreshAll()
        } else {
            Services.BluetoothService.stopScan()
            Core.ShellState.textInputFocused = false
            Core.ShellState.controlCenterSubmenu = ""
            currentSubmenu = ""
        }
    }

    onCurrentSubmenuChanged: {
        if (currentSubmenu !== "bluetooth") {
            Services.BluetoothService.stopScan()
        }
        if (currentSubmenu !== "") {
            _loadedSubmenu = currentSubmenu
        } else if (!subPage.visible) {
            _loadedSubmenu = ""
        }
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
        default: return "Control Center"
        }
    }

    component ControlPill: Rectangle {
        id: pill
        property string icon: ""
        property bool useWifiCanvas: false
        property string title: ""
        property string subtitle: ""
        property bool active: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 54
        radius: 27
        color: pillMouse.containsMouse ? root.cardHoverColor : root.cardColor

        Behavior on color {
            enabled: !Config.reducedMotion
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 10
            spacing: 8

            Rectangle {
                Layout.preferredWidth: 38
                Layout.preferredHeight: 38
                radius: 19
                color: pill.active ? Theme.accent : root.circleIdleColor

                Behavior on color {
                    enabled: !Config.reducedMotion
                    ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }

                Text {
                    anchors.centerIn: parent
                    visible: !pill.useWifiCanvas
                    text: pill.icon
                    font.family: Theme.iconFontFamily
                    font.pixelSize: 16
                    color: pill.active ? Theme.bg : Theme.fg
                }

                WifiArcIcon {
                    anchors.centerIn: parent
                    visible: pill.useWifiCanvas
                    width: 16
                    height: 16
                    bars: Services.NetworkService.wifiBars
                    activeColor: pill.active ? Theme.bg : Theme.fg
                    inactiveColor: pill.active
                        ? Qt.rgba(Theme.bg.r, Theme.bg.g, Theme.bg.b, 0.28)
                        : Qt.rgba(Theme.fg.r, Theme.fg.g, Theme.fg.b, 0.35)
                    dotColor: pill.active ? Theme.bg : Theme.fg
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
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: Theme.fg
                }

                Text {
                    Layout.fillWidth: true
                    text: pill.subtitle
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: 11
                    color: Theme.fgMuted
                }
            }
        }

        MouseArea {
            id: pillMouse
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton
            cursorShape: Qt.PointingHandCursor
            onClicked: pill.clicked()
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
                spacing: 10

                // Subtle top bar with Settings gear button
                RowLayout {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 26
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        text: "Centro de Control"
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        font.italic: false
                        color: Theme.fgMuted
                    }

                    Rectangle {
                        Layout.preferredWidth: 26
                        Layout.preferredHeight: 26
                        radius: 13
                        color: settingsBtnMouse.containsMouse ? root.cardHoverColor : root.cardColor

                        Behavior on color {
                            enabled: !Config.reducedMotion
                            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "󰒓"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 13
                            font.italic: false
                            color: settingsBtnMouse.containsMouse ? Theme.accent : Theme.fg
                        }

                        MouseArea {
                            id: settingsBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Core.ShellState.openSettings()
                        }
                    }
                }

                // Top block: 2 rows x 3 columns (4 pills + 2 circular buttons)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 10
                        rowSpacing: 10

                        // Wi-Fi / Ethernet (always uses the 3-arc Wi-Fi Canvas icon for visual consistency)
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

                        // No molestar (Focus / DND)
                        ControlPill {
                            icon: "󰍷"
                            title: "No molestar"
                            subtitle: Services.NotificationService.dnd ? "Activado" : "Desactivado"
                            active: Services.NotificationService.dnd
                            onClicked: Services.NotificationService.toggleDnd()
                        }

                        // Bluetooth
                        ControlPill {
                            icon: Services.BluetoothService.icon
                            title: "Bluetooth"
                            subtitle: Services.BluetoothService.statusLabel
                            active: Services.BluetoothService.powered
                            onClicked: root.openSubmenu("bluetooth")
                        }

                        // Modo Juego
                        ControlPill {
                            icon: "󰊗"
                            title: "Modo Juego"
                            subtitle: Config.gameMode ? "Activado" : "Desactivado"
                            active: Config.gameMode
                            onClicked: Services.SystemInfo.toggleGameMode()
                        }
                    }

                    // Column 3: Lock + Night Light circular buttons
                    ColumnLayout {
                        Layout.preferredWidth: 54
                        spacing: 10

                        // Lock
                        Rectangle {
                            Layout.preferredWidth: 54
                            Layout.preferredHeight: 54
                            radius: 27
                            color: lockMouse.containsMouse ? root.roundBtnHoverColor : root.cardColor

                            Behavior on color {
                                enabled: !Config.reducedMotion
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰌾"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 18
                                color: Theme.fg
                            }

                            MouseArea {
                                id: lockMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Core.ShellState.close()
                                    root.lockRequested()
                                }
                            }
                        }

                        // Night Light
                        Rectangle {
                            Layout.preferredWidth: 54
                            Layout.preferredHeight: 54
                            radius: 27
                            color: Services.DisplayService.nightLightEnabled
                                ? Theme.accent
                                : (nlMouse.containsMouse ? root.roundBtnHoverColor : root.cardColor)
                            opacity: Services.DisplayService.nightLightAvailable ? 1.0 : 0.65

                            Behavior on color {
                                enabled: !Config.reducedMotion
                                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                            }

                            Text {
                                anchors.centerIn: parent
                                text: "󰖔"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 18
                                color: Services.DisplayService.nightLightEnabled ? Theme.accentFg : Theme.fg
                            }

                            MouseArea {
                                id: nlMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                enabled: Services.DisplayService.nightLightAvailable
                                acceptedButtons: Qt.LeftButton
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: Services.DisplayService.toggleNightLight()
                            }
                        }
                    }
                }

                // Sound Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: soundCol.implicitHeight + 24
                    radius: 18
                    color: root.cardColor

                    ColumnLayout {
                        id: soundCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true

                            Text {
                                Layout.fillWidth: true
                                text: "Sonido"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: Theme.fg

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.openSubmenu("sound")
                                }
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
                                    color: Theme.fg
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
                            pillHeight: 26
                            trackColor: Theme.trackBg
                            trackBorderWidth: 0
                            fillColor: Theme.accent
                            fillOpacity: Services.AudioService.muted ? 0.55 : 1.0
                            minFillWidth: 28
                            iconColor: Theme.bg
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

                // Display Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: dispCol.implicitHeight + 24
                    radius: 18
                    color: root.cardColor

                    ColumnLayout {
                        id: dispCol
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                Layout.fillWidth: true
                                text: "Pantalla"
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: Theme.fg

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: root.openSubmenu("display")
                                }
                            }

                            Text {
                                visible: Services.DisplayService.brightnessAvailable
                                text: Services.DisplayService.monitors.length > 1
                                    ? (Services.DisplayService.activeMonitorName + " · " + Services.DisplayService.brightnessPercent + "%")
                                    : (Services.DisplayService.brightnessPercent + "%")
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: Theme.fgMuted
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
                                    color: Theme.fg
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
                            pillHeight: 26
                            trackColor: Theme.trackBg
                            trackBorderWidth: 0
                            fillColor: Theme.accent
                            fillOpacity: Services.DisplayService.brightnessAvailable ? 1.0 : 0.4
                            minFillWidth: 28
                            iconColor: Theme.accentFg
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

                // Notifications Card
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 96
                    radius: 18
                    color: root.cardColor

                    NotificationList {
                        anchors.fill: parent
                        anchors.margins: 12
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
                        color: backMouse.containsMouse ? Theme.surfaceHover : Theme.surface

                        RowLayout {
                            id: backRow
                            anchors.centerIn: parent
                            spacing: 4

                            Text {
                                text: "󰅁"
                                font.family: Theme.iconFontFamily
                                font.pixelSize: Theme.fontSizeSm
                                color: Theme.accent
                            }

                            Text {
                                text: "Volver"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.bold: true
                                color: Theme.fg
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
                        color: Theme.fg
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
    }
}
