import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import qs.config
import qs.core as Core
import qs.services as Services

ColumnLayout {
    id: root

    readonly property var notifService: Services.NotificationService
    spacing: 8

    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: Core.I18n.tr("Notificaciones", "Notifications")
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.weight: Font.DemiBold
            color: Theme.fgMuted
        }

        Text {
            visible: Config.notifSaveHistory && root.notifService.count > 0
            text: Core.I18n.tr("Limpiar todo", "Clear all")
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.italic: false
            color: clearMouse.containsMouse ? Theme.fg : Theme.fgMuted

            MouseArea {
                id: clearMouse
                anchors.fill: parent
                anchors.margins: -4
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton
                cursorShape: Qt.PointingHandCursor
                onClicked: root.notifService.clearAll()
            }
        }
    }

    // Empty / disabled state
    Item {
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: !Config.notifSaveHistory || root.notifService.count === 0

        Text {
            anchors.centerIn: parent
            text: Config.notifSaveHistory
                ? Core.I18n.tr("Sin notificaciones", "No notifications")
                : Core.I18n.tr("Historial desactivado", "History disabled")
            font.family: Theme.fontFamily
            font.pixelSize: 12
            font.italic: false
            color: Theme.fgMuted
        }
    }

    // Scrollable notification list
    ListView {
        id: notifList
        Layout.fillWidth: true
        Layout.fillHeight: true
        visible: Config.notifSaveHistory && root.notifService.count > 0
        spacing: 8
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: root.notifService.history

        delegate: Rectangle {
            id: notifCard
            required property var modelData
            readonly property string appLabel: modelData.appName || "Sistema"
            readonly property string initialChar: appLabel.length > 0 ? appLabel.charAt(0).toUpperCase() : "N"
            readonly property string rawAppIcon: modelData.appIcon || ""
            readonly property string resolvedIcon: {
                if (rawAppIcon === "") return ""
                if (rawAppIcon.startsWith("/") || rawAppIcon.startsWith("file://")) return rawAppIcon
                return Quickshell.hasThemeIcon(rawAppIcon) ? Quickshell.iconPath(rawAppIcon, "") : ""
            }

            width: notifList.width
            implicitHeight: itemRow.implicitHeight + 20
            radius: 14
            color: Theme.surfaceHover

            RowLayout {
                id: itemRow
                anchors.fill: parent
                anchors.topMargin: 10
                anchors.bottomMargin: 10
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 10

                // Circular avatar (app icon or initial on accent tint)
                Rectangle {
                    Layout.preferredWidth: 32
                    Layout.preferredHeight: 32
                    Layout.alignment: Qt.AlignVCenter
                    radius: 16
                    color: Qt.rgba(Theme.accent.r, Theme.accent.g, Theme.accent.b, 0.16)
                    clip: true

                    IconImage {
                        id: appIconImg
                        anchors.centerIn: parent
                        implicitSize: 20
                        visible: notifCard.resolvedIcon !== "" && status === Image.Ready
                        source: notifCard.resolvedIcon
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: !appIconImg.visible
                        text: notifCard.initialChar
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        font.bold: true
                        color: Theme.accent
                    }
                }

                // 3 compact text lines: app, summary, body
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1

                    Text {
                        Layout.fillWidth: true
                        text: notifCard.appLabel
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.fgMuted
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: (notifCard.modelData.summary || "") !== ""
                        text: notifCard.modelData.summary || ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.family: Theme.fontFamily
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.fg
                    }

                    Text {
                        Layout.fillWidth: true
                        visible: (notifCard.modelData.body || "") !== ""
                        text: notifCard.modelData.body || ""
                        textFormat: Text.PlainText
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        font.family: Theme.fontFamily
                        font.pixelSize: 11
                        color: Theme.fgMuted
                    }
                }

                // Quick mute app + individual dismiss buttons
                RowLayout {
                    Layout.alignment: Qt.AlignTop
                    spacing: 4

                    Item {
                        id: muteBtn
                        readonly property string appNameRaw: String(notifCard.modelData.appName || "").trim()
                        readonly property bool canMute: {
                            const _muted = Config.notifMutedApps
                            return appNameRaw !== "" && !root.notifService.isAppMuted(appNameRaw)
                        }

                        visible: canMute
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20

                        Text {
                            anchors.centerIn: parent
                            text: "󰂛"
                            font.family: Theme.iconFontFamily
                            font.pixelSize: 13
                            font.italic: false
                            color: muteCardMouse.containsMouse ? Theme.fg : Theme.fgMuted
                        }

                        MouseArea {
                            id: muteCardMouse
                            anchors.fill: parent
                            anchors.margins: -3
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.notifService.muteApp(muteBtn.appNameRaw)
                        }
                    }

                    Item {
                        Layout.preferredWidth: 20
                        Layout.preferredHeight: 20

                        Text {
                            anchors.centerIn: parent
                            text: "×"
                            font.family: Theme.fontFamily
                            font.pixelSize: 15
                            font.italic: false
                            color: dismissMouse.containsMouse ? Theme.fg : Theme.fgMuted
                        }

                        MouseArea {
                            id: dismissMouse
                            anchors.fill: parent
                            anchors.margins: -4
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.notifService.dismiss(notifCard.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
