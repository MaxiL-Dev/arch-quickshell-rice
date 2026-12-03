import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.UPower
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services

Scope {
    id: root

    IpcHandler {
        target: "controlCenter"
        function toggle(): void { Services.ShellState.toggleControlCenter() }
        function open(): void { Services.ShellState.openControlCenter() }
        function close(): void { Services.ShellState.closeControlCenter() }
    }

    PanelWindow {
        id: win
        visible: Services.ShellState.controlCenterOpen
        screen: {
            const mon = Hyprland.focusedMonitor
            if (mon) {
                const match = Quickshell.screens.find(s => s.name === mon.name)
                if (match) return match
            }
            return Quickshell.screens[0] || null
        }

        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
        color: Qt.rgba(0, 0, 0, 0.25)

        onVisibleChanged: {
            if (visible) {
                drawer.forceActiveFocus()
                Services.Network.scanWifi()
            }
        }

        MouseArea {
            anchors.fill: parent
            onClicked: Services.ShellState.closeControlCenter()
        }

        Rectangle {
            id: drawer
            anchors {
                top: parent.top
                right: parent.right
                topMargin: Theme.barHeight + 8
                rightMargin: 12
            }
            width: Math.max(260, Math.min(380, parent.width - 24))
            height: Math.max(260, Math.min(540, parent.height - Theme.barHeight - 24))
            radius: Theme.radius + 4
            color: Theme.colors.background
            border.color: Theme.colors.border
            border.width: 1

            Keys.onEscapePressed: Services.ShellState.closeControlCenter()

            MouseArea {
                anchors.fill: parent
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 14
                spacing: 10

                // Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        font.family: Theme.fontFamily
                        font.pixelSize: 14
                        font.bold: true
                        color: Theme.colors.foreground
                        text: "Centro de Control"
                    }

                    Rectangle {
                        implicitWidth: dndLbl.implicitWidth + 14
                        implicitHeight: 24
                        radius: Theme.radius
                        color: Services.Notifications.dnd ? Theme.colors.warning : Theme.colors.surface

                        Text {
                            id: dndLbl
                            anchors.centerIn: parent
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Services.Notifications.dnd ? Theme.colors.background : Theme.colors.foreground
                            text: Services.Notifications.dnd ? "󰂛 No molestar" : "󰂚 Activo"
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.Notifications.toggleDnd()
                        }
                    }
                }

                // Quick Controls Card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: controlsCol.implicitHeight + 20
                    radius: Theme.radius
                    color: Theme.colors.surface

                    ColumnLayout {
                        id: controlsCol
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: 10
                        }
                        spacing: 10

                        // Audio slider
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                color: Services.Audio.muted ? Theme.colors.urgent : Theme.colors.accent
                                text: Services.Audio.icon

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.Audio.toggleMute()
                                }
                            }

                            Rectangle {
                                id: audioTrack
                                Layout.fillWidth: true
                                implicitHeight: 8
                                radius: 4
                                color: Theme.colors.surfaceAlt

                                Rectangle {
                                    width: parent.width * Math.max(0, Math.min(1, Services.Audio.volume))
                                    height: parent.height
                                    radius: 4
                                    color: Services.Audio.muted ? Theme.colors.urgent : Theme.colors.accent
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: (m) => Services.Audio.setVolume(m.x / audioTrack.width)
                                    onPositionChanged: (m) => {
                                        if (pressed) Services.Audio.setVolume(m.x / audioTrack.width)
                                    }
                                }
                            }

                            Text {
                                Layout.preferredWidth: 36
                                horizontalAlignment: Text.AlignRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.colors.subtext
                                text: Services.Audio.volumePercent + "%"
                            }
                        }

                        // Brightness slider (laptop only)
                        RowLayout {
                            Layout.fillWidth: true
                            visible: Services.SystemInfo.isLaptop && Services.Brightness.available
                            spacing: 8

                            Text {
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                color: Theme.colors.warning
                                text: Services.Brightness.icon
                            }

                            Rectangle {
                                id: brightTrack
                                Layout.fillWidth: true
                                implicitHeight: 8
                                radius: 4
                                color: Theme.colors.surfaceAlt

                                Rectangle {
                                    width: parent.width * (Services.Brightness.percent / 100.0)
                                    height: parent.height
                                    radius: 4
                                    color: Theme.colors.warning
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onPressed: (m) => Services.Brightness.setBrightness((m.x / brightTrack.width) * 100)
                                    onPositionChanged: (m) => {
                                        if (pressed) Services.Brightness.setBrightness((m.x / brightTrack.width) * 100)
                                    }
                                }
                            }

                            Text {
                                Layout.preferredWidth: 36
                                horizontalAlignment: Text.AlignRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.colors.subtext
                                text: Services.Brightness.percent + "%"
                            }
                        }

                        // Network row
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Text {
                                font.family: Theme.fontFamily
                                font.pixelSize: 14
                                color: Services.Network.connected ? Theme.colors.success : Theme.colors.warning
                                text: Services.Network.icon
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 1

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 12
                                    color: Theme.colors.foreground
                                    text: Services.Network.activeName
                                }

                                Text {
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    color: Theme.colors.subtext
                                    text: "Conectividad: " + Services.Network.connectivityLabel
                                }
                            }

                            Rectangle {
                                visible: Services.Network.hasWifi
                                implicitWidth: wifiLbl.implicitWidth + 12
                                implicitHeight: 22
                                radius: Theme.radius - 2
                                color: Services.Network.wifiEnabled ? Theme.colors.accent : Theme.colors.surfaceAlt

                                Text {
                                    id: wifiLbl
                                    anchors.centerIn: parent
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Services.Network.wifiEnabled ? Theme.colors.background : Theme.colors.foreground
                                    text: Services.Network.wifiEnabled ? "Wi-Fi ON" : "Wi-Fi OFF"
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.Network.toggleWifi()
                                }
                            }
                        }

                        // Power profiles (laptop only)
                        RowLayout {
                            Layout.fillWidth: true
                            visible: Services.SystemInfo.powerProfilesAvailable
                            spacing: 6

                            Repeater {
                                model: [
                                    { label: "Ahorro", icon: "󰌪", profile: PowerProfile.PowerSaver },
                                    { label: "Normal", icon: "󰾅", profile: PowerProfile.Balanced },
                                    { label: "Turbo", icon: "󱐋", profile: PowerProfile.Performance }
                                ]

                                Rectangle {
                                    id: ppBtn
                                    required property var modelData
                                    readonly property bool active: Services.SystemInfo.powerProfile === modelData.profile
                                    visible: modelData.profile !== PowerProfile.Performance || Services.SystemInfo.hasPerformanceProfile

                                    Layout.fillWidth: true
                                    implicitHeight: 26
                                    radius: Theme.radius - 2
                                    color: ppBtn.active ? Theme.colors.accent : Theme.colors.surfaceAlt

                                    Text {
                                        anchors.centerIn: parent
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        color: ppBtn.active ? Theme.colors.background : Theme.colors.foreground
                                        text: ppBtn.modelData.icon + " " + ppBtn.modelData.label
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Services.SystemInfo.setPowerProfile(ppBtn.modelData.profile)
                                    }
                                }
                            }
                        }
                    }
                }

                // Notifications header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text {
                        Layout.fillWidth: true
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.bold: true
                        color: Theme.colors.subtext
                        text: "Notificaciones (" + Services.Notifications.count + ")"
                    }

                    Rectangle {
                        visible: Services.Notifications.count > 0
                        implicitWidth: clearLbl.implicitWidth + 12
                        implicitHeight: 22
                        radius: Theme.radius - 2
                        color: clearMouse.containsMouse ? Theme.colors.urgent : Theme.colors.surface

                        Text {
                            id: clearLbl
                            anchors.centerIn: parent
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: clearMouse.containsMouse ? Theme.colors.background : Theme.colors.foreground
                            text: "Limpiar"
                        }

                        MouseArea {
                            id: clearMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Services.Notifications.clearAll()
                        }
                    }
                }

                // Notification history list
                ListView {
                    id: notifList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true
                    spacing: 6
                    model: Services.Notifications.history

                    delegate: Rectangle {
                        id: histCard
                        required property var modelData
                        readonly property var notif: modelData.notif

                        width: notifList.width
                        implicitHeight: histCol.implicitHeight + 16
                        radius: Theme.radius
                        color: Theme.colors.surface

                        ColumnLayout {
                            id: histCol
                            anchors {
                                left: parent.left
                                right: parent.right
                                top: parent.top
                                margins: 8
                            }
                            spacing: 3

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: Theme.colors.accent
                                    text: histCard.notif ? (histCard.notif.appName || "Sistema") : "Sistema"
                                }

                                Text {
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 10
                                    color: Theme.colors.subtext
                                    text: histCard.modelData.timestamp || ""
                                }

                                Text {
                                    font.family: Theme.fontFamily
                                    font.pixelSize: 11
                                    color: histClose.containsMouse ? Theme.colors.urgent : Theme.colors.subtext
                                    text: ""

                                    MouseArea {
                                        id: histClose
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: Services.Notifications.dismiss(histCard.modelData.id)
                                    }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                wrapMode: Text.Wrap
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                font.bold: true
                                color: Theme.colors.foreground
                                text: histCard.notif ? histCard.notif.summary : ""
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: text !== ""
                                wrapMode: Text.Wrap
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.colors.subtext
                                text: histCard.notif ? histCard.notif.body : ""
                            }
                        }
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: Services.Notifications.count === 0
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        color: Theme.colors.subtext
                        text: "Sin notificaciones"
                    }
                }
            }
        }
    }
}
