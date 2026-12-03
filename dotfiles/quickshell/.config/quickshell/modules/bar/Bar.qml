import Quickshell
import QtQuick
import QtQuick.Layouts
import qs.config
import qs.services as Services
import qs.modules.bar.widgets as Widgets

Scope {
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: barWin
            required property var modelData
            screen: modelData

            anchors { top: true; left: true; right: true }
            implicitHeight: Theme.barHeight
            color: Theme.colors.background

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: Theme.padding
                anchors.rightMargin: Theme.padding
                spacing: 8

                Rectangle {
                    implicitWidth: 24
                    implicitHeight: 22
                    radius: Theme.radius
                    color: Services.ShellState.launcherOpen
                           ? Theme.colors.accent
                           : (launcherMouse.containsMouse ? Theme.colors.surfaceAlt : Theme.colors.surface)

                    Text {
                        anchors.centerIn: parent
                        font.family: Theme.fontFamily
                        font.pixelSize: 13
                        color: Services.ShellState.launcherOpen ? Theme.colors.background : Theme.colors.accent
                        text: "󰣇"
                    }

                    MouseArea {
                        id: launcherMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: Services.ShellState.toggleLauncher()
                    }
                }

                Widgets.Workspaces { screenName: modelData.name }

                Item { Layout.fillWidth: true }
                Widgets.Clock {}
                Item { Layout.fillWidth: true }

                Widgets.SystemTray { barWindow: barWin }
                Widgets.Network {}
                Widgets.Audio {}

                Loader {
                    active: Services.SystemInfo.isLaptop && Services.Brightness.available
                    visible: active
                    sourceComponent: Widgets.Brightness {}
                }

                Loader {
                    active: Services.SystemInfo.isLaptop
                    visible: active
                    sourceComponent: Widgets.Battery {}
                }

                Widgets.ControlCenterButton {}
            }
        }
    }
}
