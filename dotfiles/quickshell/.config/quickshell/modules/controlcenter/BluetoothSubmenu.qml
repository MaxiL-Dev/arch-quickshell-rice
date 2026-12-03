import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services as Services

ColumnLayout {
    id: root

    readonly property var bt: Services.BluetoothService
    spacing: 10

    // Bluetooth power + scan row
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        ToggleTile {
            Layout.fillWidth: true
            implicitHeight: 44
            icon: root.bt.icon
            title: "Bluetooth"
            subtitle: root.bt.statusLabel
            active: root.bt.powered
            interactive: root.bt.available
            onToggled: root.bt.togglePower()
        }

        IconButton {
            visible: root.bt.available && root.bt.powered
            size: 44
            icon: root.bt.discovering ? "󰑐" : "󰚰"
            active: root.bt.discovering
            onClicked: root.bt.toggleScan()
        }
    }

    // Fallback when no adapter or powered off
    Rectangle {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !root.bt.available || !root.bt.powered
        radius: Theme.radiusMd
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        Column {
            anchors.centerIn: parent
            spacing: 6

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: "󰂲"
                font.family: Theme.iconFontFamily
                font.pixelSize: 24
                color: Theme.fgMuted
            }

            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: !root.bt.available ? "Sin adaptador Bluetooth disponible" : "Bluetooth apagado"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                color: Theme.fgMuted
            }
        }
    }

    // Paired & Nearby lists
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: root.bt.available && root.bt.powered
        contentHeight: btCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: btCol
            width: parent.width
            spacing: 8

            Text {
                text: "Paired (" + root.bt.pairedDevices.length + ")"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                font.bold: true
                color: Theme.fgMuted
            }

            Repeater {
                model: root.bt.pairedDevices

                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 42
                    radius: Theme.radiusMd
                    color: Theme.surface
                    border.width: 1
                    border.color: modelData.connected ? Theme.accent : Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: modelData.connected ? "󰂱" : "󰂯"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSizeMd
                            color: modelData.connected ? Theme.accent : Theme.fgMuted
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: modelData.name || modelData.deviceName || modelData.address
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.bold: modelData.connected
                                color: Theme.fg
                            }

                            Text {
                                visible: modelData.batteryAvailable
                                text: "Batería: " + Math.round(modelData.battery * 100) + "%"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: Theme.fgMuted
                            }
                        }

                        Rectangle {
                            implicitWidth: actTxt.implicitWidth + 14
                            implicitHeight: 26
                            radius: 13
                            color: actMouse.containsMouse ? Theme.accent : Theme.surfaceHover

                            Text {
                                id: actTxt
                                anchors.centerIn: parent
                                text: modelData.connected ? "Disconnect" : "Connect"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                font.bold: true
                                color: actMouse.containsMouse ? Theme.accentFg : Theme.fg
                            }

                            MouseArea {
                                id: actMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (modelData.connected) {
                                        root.bt.disconnect(modelData)
                                    } else {
                                        root.bt.connect(modelData)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Text {
                visible: root.bt.nearbyDevices.length > 0 || root.bt.discovering
                text: root.bt.discovering ? "Nearby (escaneando...)" : "Nearby"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                font.bold: true
                color: Theme.fgMuted
            }

            Repeater {
                model: root.bt.nearbyDevices

                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Theme.radiusMd
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.border

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: "󰂯"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: Theme.fontSizeMd
                            color: Theme.fgMuted
                        }

                        Text {
                            Layout.fillWidth: true
                            text: modelData.name || modelData.deviceName || modelData.address
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: Theme.fontSizeSm
                            color: Theme.fg
                        }

                        Rectangle {
                            implicitWidth: pairTxt.implicitWidth + 14
                            implicitHeight: 26
                            radius: 13
                            color: pairMouse.containsMouse ? Theme.accent : Theme.surfaceHover

                            Text {
                                id: pairTxt
                                anchors.centerIn: parent
                                text: modelData.pairing ? "Pairing..." : "Pair"
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                font.bold: true
                                color: pairMouse.containsMouse ? Theme.accentFg : Theme.fg
                            }

                            MouseArea {
                                id: pairMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.bt.pair(modelData)
                            }
                        }
                    }
                }
            }
        }
    }
}
