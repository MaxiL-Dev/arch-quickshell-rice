import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.SystemTray
import qs.config

RowLayout {
    id: root
    required property PanelWindow barWindow

    spacing: 6
    visible: SystemTray.items.values.length > 0

    Repeater {
        model: SystemTray.items

        Item {
            id: trayItem
            required property SystemTrayItem modelData

            implicitWidth: 22
            implicitHeight: 22

            Rectangle {
                anchors.fill: parent
                radius: Theme.radius - 2
                color: trayMouse.containsMouse ? Theme.colors.surfaceAlt : Theme.colors.surface
            }

            IconImage {
                anchors.centerIn: parent
                implicitSize: 15
                source: trayItem.modelData.icon
            }

            QsMenuAnchor {
                id: menuAnchor
                menu: trayItem.modelData.menu
                anchor.window: root.barWindow
                anchor.rect.x: trayItem.mapToItem(root.barWindow.contentItem, 0, 0).x
                anchor.rect.y: root.barWindow.height
                anchor.rect.width: trayItem.width
                anchor.rect.height: 1
            }

            MouseArea {
                id: trayMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor

                onClicked: (mouse) => {
                    if (mouse.button === Qt.LeftButton) {
                        if (trayItem.modelData.onlyMenu && trayItem.modelData.hasMenu) {
                            menuAnchor.open()
                        } else {
                            trayItem.modelData.activate()
                        }
                    } else if (mouse.button === Qt.MiddleButton) {
                        trayItem.modelData.secondaryActivate()
                    } else if (mouse.button === Qt.RightButton) {
                        if (trayItem.modelData.hasMenu) {
                            menuAnchor.open()
                        } else {
                            const pos = trayItem.mapToItem(root.barWindow.contentItem, 0, root.barWindow.height)
                            trayItem.modelData.display(root.barWindow, pos.x, pos.y)
                        }
                    }
                }

                onWheel: (wheel) => {
                    trayItem.modelData.scroll(wheel.angleDelta.y, false)
                }
            }
        }
    }
}
