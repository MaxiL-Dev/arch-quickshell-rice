import QtQuick
import QtQuick.Layouts
import Quickshell.Services.Notifications
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    readonly property var notifSvc: Services.NotificationService
    readonly property var toast: notifSvc.activeToast
    readonly property bool isCritical: toast && toast.notif && toast.notif.urgency === NotificationUrgency.Critical

    Connections {
        target: Services.NotificationService
        function onToastReceived(entry) {
            Core.ShellState.open("toast")
        }
        function onHasToastChanged() {
            if (!Services.NotificationService.hasToast) {
                Core.ShellState.closeIf("toast")
            }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: {
            root.notifSvc.dismissToast()
            Core.ShellState.open("controlCenter")
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.margins: Config.innerPadding + 2
        spacing: 10

        Rectangle {
            Layout.preferredWidth: 38
            Layout.preferredHeight: 38
            radius: 19
            color: root.isCritical ? Theme.urgent : Theme.surface
            border.width: 1
            border.color: root.isCritical ? Theme.urgent : Theme.accent

            Text {
                anchors.centerIn: parent
                text: root.isCritical ? "󰀨" : "󰂚"
                font.family: Theme.iconFontFamily
                font.pixelSize: Theme.fontSizeLg
                color: root.isCritical ? Theme.accentFg : Theme.accent
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 2

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    text: root.toast ? root.toast.appName : ""
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    font.bold: true
                    color: root.isCritical ? Theme.urgent : Theme.accent
                }

                Text {
                    text: root.toast ? root.toast.timestamp : ""
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeXs
                    color: Theme.fgMuted
                }
            }

            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.toast ? root.toast.summary : ""
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeSm
                font.bold: true
                color: Theme.fg
            }

            Text {
                Layout.fillWidth: true
                visible: text !== ""
                text: root.toast ? root.toast.body : ""
                elide: Text.ElideRight
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                color: Theme.fgMuted
            }
        }

        IconButton {
            size: 26
            icon: "󰅖"
            iconSize: Theme.fontSizeXs
            onClicked: {
                root.notifSvc.dismissToast()
                Core.ShellState.closeIf("toast")
            }
        }
    }
}
