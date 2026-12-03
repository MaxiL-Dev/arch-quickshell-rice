import QtQuick
import QtQuick.Layouts
import qs.config
import qs.core as Core
import qs.components
import qs.services as Services

Item {
    id: root

    readonly property bool isActive: Core.ShellState.activeMode === "controlCenter"
    readonly property int unreadCount: Services.NotificationService.count
    readonly property bool dndActive: Services.NotificationService.dnd
    readonly property bool showBattery: Services.SystemInfo.isLaptop
    readonly property int batteryPercent: Services.SystemInfo.batteryPercent
    readonly property bool onBattery: Services.SystemInfo.onBattery
    readonly property bool shouldShow: !Config.gameMode

    visible: width > 0
    implicitWidth: shouldShow ? Math.max(Config.collapsedHeight, row.implicitWidth + (showBattery ? 20 : 0)) : 0
    implicitHeight: Config.collapsedHeight
    clip: true

    Behavior on implicitWidth {
        enabled: !Config.reducedMotion
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    IslandSurface {
        anchors.fill: parent
        cornerRadius: height / 2
        topFlat: Config.notchMode
        elevated: root.isActive || (Config.stageLiftOnHover && satMouse.containsMouse)
        color: root.isActive ? Theme.accent : (satMouse.containsMouse ? Theme.surfaceHover : Theme.bgAlpha)

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: 6

            Text {
                text: "󰒓"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeMd
                color: root.isActive ? Theme.accentFg : Theme.fg
            }

            Text {
                visible: root.showBattery
                text: (root.onBattery ? "󰁹 " : "󰂄 ") + root.batteryPercent + "%"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                font.bold: true
                color: root.isActive
                    ? Theme.accentFg
                    : (root.batteryPercent <= 20 && root.onBattery ? Theme.urgent : Theme.fgMuted)
            }
        }

        // Unread notification indicator dot
        Rectangle {
            visible: root.unreadCount > 0 && !root.dndActive && !root.isActive
            width: 7
            height: 7
            radius: 3.5
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 4
            color: Theme.accent
            border.width: 1
            border.color: Theme.bg
        }

        MouseArea {
            id: satMouse
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: Core.ShellState.toggle("controlCenter")
        }
    }
}
