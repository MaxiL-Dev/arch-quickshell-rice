import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services as Services

ColumnLayout {
    id: root

    readonly property var net: Services.NetworkService
    property string passwordTargetSsid: ""
    spacing: 10

    // Wi-Fi power + Scan row
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        ToggleTile {
            Layout.fillWidth: true
            implicitHeight: 44
            icon: root.net.hasWifiDevice ? (root.net.wifiEnabled ? "󰤨" : "󰤭") : "󰈀"
            title: root.net.hasWifiDevice ? "Wi-Fi" : "Ethernet"
            subtitle: root.net.activeName
            active: root.net.hasWifiDevice ? root.net.wifiEnabled : root.net.connected
            interactive: root.net.hasWifiDevice
            onToggled: root.net.toggleWifi()
        }

        IconButton {
            visible: root.net.hasWifiDevice && root.net.wifiEnabled
            size: 44
            icon: root.net.scanning ? "󰑐" : "󰚰"
            active: root.net.scanning
            onClicked: root.net.scan()
        }
    }

    // Current connection card with Disconnect
    Rectangle {
        Layout.fillWidth: true
        visible: root.net.isWifi && root.net.connectedSsid !== ""
        implicitHeight: curRow.implicitHeight + 16
        radius: Theme.radiusMd
        color: Theme.surface
        border.width: 1
        border.color: Theme.accent

        RowLayout {
            id: curRow
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            Text {
                text: root.net.icon
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSizeLg
                color: Theme.accent
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    Layout.fillWidth: true
                    text: root.net.connectedSsid
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: Theme.fg
                }

                Text {
                    text: "Conectado • " + root.net.signalStrength + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    color: Theme.fgMuted
                }
            }

            Rectangle {
                implicitWidth: discTxt.implicitWidth + 16
                implicitHeight: 28
                radius: 14
                color: discMouse.containsMouse ? Theme.urgent : Theme.surfaceHover

                Text {
                    id: discTxt
                    anchors.centerIn: parent
                    text: "Disconnect"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    font.bold: true
                    color: discMouse.containsMouse ? Theme.accentFg : Theme.fg
                }

                MouseArea {
                    id: discMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.net.disconnect()
                }
            }
        }
    }

    // Inline password prompt when connecting to secured SSID
    Rectangle {
        Layout.fillWidth: true
        visible: root.passwordTargetSsid !== ""
        implicitHeight: pwCol.implicitHeight + 16
        radius: Theme.radiusMd
        color: Theme.surface
        border.width: 1
        border.color: Theme.accent

        ColumnLayout {
            id: pwCol
            anchors.fill: parent
            anchors.margins: 10
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: "Clave para " + root.passwordTargetSsid
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                font.bold: true
                color: Theme.fg
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                SearchInput {
                    id: pwInput
                    Layout.fillWidth: true
                    implicitHeight: 34
                    icon: "󰌾"
                    placeholder: "Contraseña Wi-Fi..."
                    onAccepted: {
                        root.net.connect(root.passwordTargetSsid, pwInput.text)
                        pwInput.clear()
                        root.passwordTargetSsid = ""
                    }
                    onEscapePressed: {
                        pwInput.clear()
                        root.passwordTargetSsid = ""
                    }
                }

                IconButton {
                    size: 34
                    icon: "󰄬"
                    active: true
                    onClicked: {
                        root.net.connect(root.passwordTargetSsid, pwInput.text)
                        pwInput.clear()
                        root.passwordTargetSsid = ""
                    }
                }
            }
        }
    }

    // Error banner
    Text {
        Layout.fillWidth: true
        visible: root.net.lastError !== ""
        text: root.net.lastError
        wrapMode: Text.WordWrap
        font.family: Theme.fontFamily
        font.pixelSize: Theme.fontSizeXs
        color: Theme.urgent
    }

    // Fallback when no Wi-Fi adapter exists (e.g., VM / desktop Ethernet)
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !root.net.hasWifiDevice || !root.net.wifiEnabled
        radius: Theme.radiusMd
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        Column {
            anchors.centerIn: parent
            spacing: 6

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.net.hasWifiDevice ? "󰤭" : "󰈀"
                font.family: Theme.iconFontFamily
                font.pixelSize: 24
                color: Theme.fgMuted
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.net.hasWifiDevice ? "Wi-Fi desactivado" : "Sin adaptador Wi-Fi detectado"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                color: Theme.fgMuted
            }
        }
    }

    // Scanned Wi-Fi networks list
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.net.hasWifiDevice && root.net.wifiEnabled
        contentHeight: netsCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: netsCol
            width: parent.width
            spacing: 6

            Repeater {
                model: root.net.networks

                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 42
                    radius: Theme.radiusMd
                    color: Theme.surface
                    border.width: 1
                    border.color: modelData.active ? Theme.accent : Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: {
                                if (modelData.signal >= 75) return "󰤨"
                                if (modelData.signal >= 50) return "󰤥"
                                if (modelData.signal >= 25) return "󰤢"
                                return "󰤟"
                            }
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSizeMd
                            color: modelData.active ? Theme.accent : Theme.fg
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.ssid
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSm
                            font.bold: modelData.active
                            color: Theme.fg
                        }

                        Text {
                            visible: modelData.security !== "" && modelData.security !== "--"
                            text: "󰌾"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.fgMuted
                        }

                        Text {
                            text: modelData.signal + "%"
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeXs
                            color: Theme.fgMuted
                        }

                        Rectangle {
                            visible: !modelData.active
                            implicitWidth: connTxt.implicitWidth + 14
                            implicitHeight: 26
                            radius: 13
                            color: connMouse.containsMouse ? Theme.accent : Theme.surfaceHover

                            Text {
                                id: connTxt
                                anchors.centerIn: parent
                                text: root.net.connectingSsid === modelData.ssid ? "..." : "Connect"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                font.bold: true
                                color: connMouse.containsMouse ? Theme.accentFg : Theme.fg
                            }

                            MouseArea {
                                id: connMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.security !== "" && modelData.security !== "--") {
                                        root.passwordTargetSsid = modelData.ssid
                                        pwInput.focusInput()
                                    } else {
                                        root.net.connect(modelData.ssid, "")
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
