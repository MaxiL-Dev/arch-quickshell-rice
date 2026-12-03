import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import Quickshell.Services.Notifications
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services

Scope {
    PanelWindow {
        id: win
        visible: Services.Notifications.popupCount > 0
        screen: {
            const mon = Hyprland.focusedMonitor
            if (mon) {
                const match = Quickshell.screens.find(s => s.name === mon.name)
                if (match) return match
            }
            return Quickshell.screens[0] || null
        }

        anchors { top: true; right: true }
        margins { top: Theme.barHeight + 8; right: 12 }
        exclusionMode: ExclusionMode.Ignore
        focusable: false
        WlrLayershell.layer: WlrLayer.Overlay
        color: "transparent"

        implicitWidth: Math.min(340, screen ? screen.width - 24 : 340)
        implicitHeight: popupCol.implicitHeight

        ColumnLayout {
            id: popupCol
            width: parent.width
            spacing: 8

            Repeater {
                model: Services.Notifications.popups

                Rectangle {
                    id: toast
                    required property var modelData
                    readonly property var notif: modelData.notif
                    readonly property bool isCritical: notif && notif.urgency === NotificationUrgency.Critical

                    Layout.fillWidth: true
                    implicitHeight: toastCol.implicitHeight + 20
                    radius: Theme.radius + 2
                    color: Theme.colors.background
                    border.color: isCritical ? Theme.colors.urgent : Theme.colors.accent
                    border.width: 1

                    Timer {
                        running: true
                        interval: (toast.notif && toast.notif.expireTimeout > 0)
                                  ? toast.notif.expireTimeout * 1000
                                  : 5000
                        onTriggered: Services.Notifications.dismissPopup(toast.modelData.id)
                    }

                    ColumnLayout {
                        id: toastCol
                        anchors {
                            left: parent.left
                            right: parent.right
                            top: parent.top
                            margins: 10
                        }
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.colors.accent
                                text: toast.notif ? (toast.notif.appName || "Notificación") : "Notificación"
                            }

                            Text {
                                font.family: Theme.fontFamily
                                font.pixelSize: 11
                                color: Theme.colors.subtext
                                text: toast.modelData.timestamp || ""
                            }

                            Text {
                                font.family: Theme.fontFamily
                                font.pixelSize: 12
                                color: closeMouse.containsMouse ? Theme.colors.urgent : Theme.colors.subtext
                                text: ""

                                MouseArea {
                                    id: closeMouse
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: Services.Notifications.dismissPopup(toast.modelData.id)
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
                            text: toast.notif ? toast.notif.summary : ""
                        }

                        Text {
                            Layout.fillWidth: true
                            visible: text !== ""
                            wrapMode: Text.Wrap
                            maximumLineCount: 4
                            elide: Text.ElideRight
                            font.family: Theme.fontFamily
                            font.pixelSize: 11
                            color: Theme.colors.subtext
                            text: toast.notif ? toast.notif.body : ""
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            visible: toast.notif && toast.notif.actions.length > 0
                            spacing: 6

                            Repeater {
                                model: toast.notif ? toast.notif.actions : []

                                Rectangle {
                                    required property var modelData
                                    implicitWidth: actionLbl.implicitWidth + 14
                                    implicitHeight: 24
                                    radius: Theme.radius - 2
                                    color: actMouse.containsMouse ? Theme.colors.accent : Theme.colors.surface

                                    Text {
                                        id: actionLbl
                                        anchors.centerIn: parent
                                        font.family: Theme.fontFamily
                                        font.pixelSize: 11
                                        color: actMouse.containsMouse ? Theme.colors.background : Theme.colors.foreground
                                        text: modelData.text
                                    }

                                    MouseArea {
                                        id: actMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            modelData.invoke()
                                            Services.Notifications.dismissPopup(toast.modelData.id)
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
}
