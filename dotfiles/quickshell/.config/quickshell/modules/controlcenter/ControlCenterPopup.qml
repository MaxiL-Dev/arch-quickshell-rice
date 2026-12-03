import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    property string currentSubmenu: Core.ShellState.controlCenterSubmenu

    onVisibleChanged: {
        if (visible) {
            Services.NetworkService.refresh()
            Services.DisplayService.refreshAll()
        } else {
            Core.ShellState.controlCenterSubmenu = ""
            currentSubmenu = ""
        }
    }

    Connections {
        target: Core.ShellState
        function onControlCenterSubmenuChanged() {
            root.currentSubmenu = Core.ShellState.controlCenterSubmenu
        }
    }

    function openSubmenu(name) {
        Core.ShellState.controlCenterSubmenu = name
        currentSubmenu = name
    }

    function goBack() {
        Core.ShellState.controlCenterSubmenu = ""
        currentSubmenu = ""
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

    Item {
        id: viewport
        anchors.fill: parent
        anchors.margins: Config.innerPadding + 4
        clip: true

        // Main view (slides left when a submenu opens)
        Item {
            id: mainPage
            width: viewport.width
            height: viewport.height
            x: root.currentSubmenu === "" ? 0 : -viewport.width
            opacity: root.currentSubmenu === "" ? 1.0 : 0.0
            visible: x > -viewport.width

            Behavior on x {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
            }

            Behavior on opacity {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 10

                // Top header bar
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        text: "Control Center"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeLg
                        font.bold: true
                        color: Theme.fg
                    }

                    // Circular Night Light quick button
                    IconButton {
                        visible: Config.controlCenterLayout.showNightLight
                        size: 32
                        icon: "󰖔"
                        iconSize: Theme.fontSizeMd
                        active: Services.DisplayService.nightLightEnabled
                        activeColor: Theme.warning
                        interactive: Services.DisplayService.nightLightSupported
                        opacity: Services.DisplayService.nightLightSupported ? 1.0 : 0.45
                        onClicked: Services.DisplayService.toggleNightLight()
                    }

                    // Optional Power Profile pill on laptop
                    IconButton {
                        visible: Services.SystemInfo.powerProfilesAvailable
                        size: 32
                        icon: Services.SystemInfo.powerProfileIcon
                        iconSize: Theme.fontSizeMd
                        onClicked: Services.SystemInfo.cyclePowerProfile()
                    }

                    IconButton {
                        size: 32
                        icon: "󰒓"
                        iconSize: Theme.fontSizeMd
                        onClicked: {
                            Core.ShellState.close()
                            Core.ShellState.openSettings()
                        }
                    }
                }

                // Configurable section order from Config.controlCenterLayout.order
                Repeater {
                    model: Config.controlCenterLayout.order

                    Loader {
                        required property string modelData
                        visible: item !== null
                        Layout.fillWidth: true
                        Layout.fillHeight: modelData === "notifications"

                        sourceComponent: {
                            if (modelData === "toggles") return togglesBlock
                            if (modelData === "sliders") return slidersBlock
                            if (modelData === "notifications" && Config.controlCenterLayout.showNotifications) {
                                return notificationsBlock
                            }
                            return null
                        }
                    }
                }

                Item {
                    Layout.fillHeight: true
                    visible: !Config.controlCenterLayout.showNotifications
                }
            }
        }

        // Submenu view (slides in from right)
        Item {
            id: subPage
            width: viewport.width
            height: viewport.height
            x: root.currentSubmenu !== "" ? 0 : viewport.width
            opacity: root.currentSubmenu !== "" ? 1.0 : 0.0
            visible: x < viewport.width

            Behavior on x {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
            }

            Behavior on opacity {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            ColumnLayout {
                anchors.fill: parent
                spacing: 10

                // Drill-down back header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        implicitWidth: backRow.implicitWidth + 16
                        implicitHeight: 30
                        radius: 15
                        color: backMouse.containsMouse ? Theme.surfaceHover : Theme.surface
                        border.width: 1
                        border.color: Theme.border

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
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    source: {
                        switch (root.currentSubmenu) {
                        case "wifi": return "WifiSubmenu.qml"
                        case "bluetooth": return "BluetoothSubmenu.qml"
                        case "sound": return "SoundSubmenu.qml"
                        case "display": return "DisplaySubmenu.qml"
                        default: return ""
                        }
                    }
                }
            }
        }
    }

    Component {
        id: togglesBlock

        GridLayout {
            columns: 2
            columnSpacing: 8
            rowSpacing: 8

            ToggleTile {
                visible: Config.controlCenterLayout.showWifi
                Layout.fillWidth: true
                icon: Services.NetworkService.icon
                title: Services.NetworkService.hasWifiDevice ? "Wi-Fi" : "Red"
                subtitle: Services.NetworkService.activeName
                active: Services.NetworkService.connected || (Services.NetworkService.hasWifiDevice && Services.NetworkService.wifiEnabled)
                hasSubmenu: true
                onToggled: {
                    if (Services.NetworkService.hasWifiDevice) {
                        Services.NetworkService.toggleWifi()
                    } else {
                        root.openSubmenu("wifi")
                    }
                }
                onSubmenuClicked: root.openSubmenu("wifi")
            }

            ToggleTile {
                visible: Config.controlCenterLayout.showBluetooth
                Layout.fillWidth: true
                icon: Services.BluetoothService.icon
                title: "Bluetooth"
                subtitle: Services.BluetoothService.statusLabel
                active: Services.BluetoothService.powered
                hasSubmenu: true
                onToggled: {
                    if (Services.BluetoothService.available) {
                        Services.BluetoothService.togglePower()
                    } else {
                        root.openSubmenu("bluetooth")
                    }
                }
                onSubmenuClicked: root.openSubmenu("bluetooth")
            }

            ToggleTile {
                visible: Config.controlCenterLayout.showFocus
                Layout.fillWidth: true
                icon: Services.NotificationService.dnd ? "󰂛" : "󰂚"
                title: "Focus"
                subtitle: Services.NotificationService.dnd ? "DND activo" : "Normal"
                active: Services.NotificationService.dnd
                onToggled: Services.NotificationService.toggleDnd()
            }

            ToggleTile {
                visible: Config.controlCenterLayout.showGameMode
                Layout.fillWidth: true
                icon: "󰊗"
                title: "Game Mode"
                subtitle: Config.gameMode ? "Compacto" : "Normal"
                active: Config.gameMode
                onToggled: Services.SystemInfo.toggleGameMode()
            }
        }
    }

    Component {
        id: slidersBlock

        ColumnLayout {
            spacing: 8

            PillSlider {
                visible: Config.controlCenterLayout.showSound
                Layout.fillWidth: true
                icon: Services.AudioService.icon
                label: "Sonido"
                value: Services.AudioService.volume
                muted: Services.AudioService.muted
                hasSubmenu: true
                onMoved: (v) => Services.AudioService.setVolume(v)
                onIconClicked: Services.AudioService.toggleMute()
                onSubmenuClicked: root.openSubmenu("sound")
            }

            PillSlider {
                visible: Config.controlCenterLayout.showDisplay
                Layout.fillWidth: true
                icon: Services.DisplayService.brightnessIcon
                label: Services.DisplayService.brightnessAvailable ? "Brillo" : "Pantalla"
                value: Services.DisplayService.brightnessAvailable ? (Services.DisplayService.brightnessPercent / 100.0) : 1.0
                showPercent: Services.DisplayService.brightnessAvailable
                fillColor: Theme.warning
                hasSubmenu: true
                onMoved: (v) => {
                    if (Services.DisplayService.brightnessAvailable) {
                        Services.DisplayService.setBrightness(v * 100)
                    }
                }
                onIconClicked: root.openSubmenu("display")
                onSubmenuClicked: root.openSubmenu("display")
            }
        }
    }

    Component {
        id: notificationsBlock

        NotificationList {}
    }
}
