import QtQuick
import QtQuick.Layouts
import qs.config
import qs.components
import qs.services as Services

ColumnLayout {
    id: root

    readonly property var notifService: Services.NotificationService
    spacing: 8

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: "Notificaciones" + (root.notifService.count > 0 ? " (" + root.notifService.count + ")" : "")
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            font.bold: true
            color: Theme.fg
        }

        Rectangle {
            visible: root.notifService.count > 0
            implicitWidth: clearTxt.implicitWidth + 14
            implicitHeight: 22
            radius: 11
            color: clearMouse.containsMouse ? Theme.surfaceHover : Theme.surface
            border.width: 1
            border.color: Theme.border

            Text {
                id: clearTxt
                anchors.centerIn: parent
                text: "Clear all"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                color: Theme.fgMuted
            }

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.notifService.clearAll()
            }
        }
    }

    // Empty state
    Rectangle {
        Layout.fillWidth: true
        Layout.preferredHeight: 64
        visible: root.notifService.count === 0
        radius: Theme.radiusMd
        color: Theme.surface
        border.width: 1
        border.color: Theme.border

        Text {
            anchors.centerIn: parent
            text: root.notifService.dnd ? "Modo Focus activo (sin interrupciones)" : "Sin notificaciones recientes"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            color: Theme.fgMuted
        }
    }

    // Scrollable notification history
    Flickable {
        Layout.fillWidth: true
        Layout.fillHeight: true
        Layout.minimumHeight: 80
        Layout.maximumHeight: 170
        visible: root.notifService.count > 0
        contentHeight: notifCol.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds

        ColumnLayout {
            id: notifCol
            width: parent.width
            spacing: 6

            Repeater {
                model: root.notifService.history

                Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: itemRow.implicitHeight + 14
                    radius: Theme.radiusMd
                    color: Theme.surface
                    border.width: 1
                    border.color: Theme.border

                    RowLayout {
                        id: itemRow
                        anchors.fill: parent
                        anchors.margins: 8
                        spacing: 8

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.appName
                                    elide: Text.ElideRight
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeXs
                                    font.bold: true
                                    color: Theme.accent
                                }

                                Text {
                                    text: modelData.timestamp
                                    font.family: Theme.fontFamily
                                    font.pixelSize: Theme.fontSizeXs
                                    color: Theme.fgMuted
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: modelData.summary !== ""
                                text: modelData.summary
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeSm
                                font.bold: true
                                color: Theme.fg
                            }

                            Text {
                                Layout.fillWidth: true
                                visible: modelData.body !== ""
                                text: modelData.body
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSizeXs
                                color: Theme.fgMuted
                            }
                        }

                        IconButton {
                            size: 24
                            icon: "󰅖"
                            iconSize: Theme.fontSizeXs
                            onClicked: root.notifService.dismiss(modelData.id)
                        }
                    }
                }
            }
        }
    }
}
