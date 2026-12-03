import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import qs.config
import qs.core as Core
import qs.services as Services

Item {
    id: root

    property bool hovered: pillMouse.containsMouse
    property string timeText: ""
    property string dateText: ""

    readonly property bool showDate: (Core.ShellState.activeMode === "hoverClock" || hovered) && !Config.gameMode
    readonly property int activeWsId: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1
    readonly property bool dndActive: Services.NotificationService.dnd
    readonly property bool showBatteryBadge: Config.showStatusIcons && !Config.gameMode && Services.SystemInfo.isLaptop

    implicitWidth: Math.max(Config.gameMode ? 120 : Config.collapsedWidth, contentRow.implicitWidth + Config.innerPadding * 2)
    implicitHeight: Config.collapsedHeight

    Behavior on implicitWidth {
        enabled: !Config.reducedMotion
        NumberAnimation { duration: Theme.animNormal; easing.type: Easing.OutCubic }
    }

    function updateClock() {
        const now = new Date()
        timeText = Qt.formatDateTime(now, "HH:mm")
        dateText = Qt.formatDateTime(now, "ddd dd").toUpperCase()
    }

    Component.onCompleted: updateClock()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.updateClock()
    }

    RowLayout {
        id: contentRow
        anchors.centerIn: parent
        spacing: 8

        // Subtle Hyprland active workspace pill
        Rectangle {
            id: wsPill
            implicitWidth: wsText.implicitWidth + 12
            implicitHeight: 20
            radius: 10
            color: Theme.surface
            border.width: 1
            border.color: Theme.border

            Text {
                id: wsText
                anchors.centerIn: parent
                text: root.activeWsId
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                font.bold: true
                color: Theme.accent
            }
        }

        // Current time (HH:mm)
        Text {
            text: root.timeText
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeMd
            font.bold: true
            color: Theme.fg
        }

        // Hover-expanded day & date (e.g. SAB 12)
        Item {
            id: dateWrapper
            Layout.preferredWidth: root.showDate ? dateLabel.implicitWidth + 4 : 0
            Layout.preferredHeight: 20
            clip: true
            visible: Layout.preferredWidth > 0

            Behavior on Layout.preferredWidth {
                enabled: !Config.reducedMotion
                NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            Text {
                id: dateLabel
                anchors.centerIn: parent
                text: root.dateText
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSizeXs
                font.bold: true
                color: Theme.accent
                opacity: root.showDate ? 1.0 : 0.0

                Behavior on opacity {
                    enabled: !Config.reducedMotion
                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }
            }
        }

        // Micro-status indicators (DND / compact battery)
        Text {
            visible: Config.showStatusIcons && !Config.gameMode && root.dndActive
            text: "󰂛"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSm
            color: Theme.warning
        }

        Text {
            visible: root.showBatteryBadge && Services.SystemInfo.batteryPercent <= 25 && Services.SystemInfo.onBattery
            text: "󰁺 " + Services.SystemInfo.batteryPercent + "%"
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeXs
            font.bold: true
            color: Theme.urgent
        }
    }

    MouseArea {
        id: pillMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onEntered: Core.ShellState.setHoverClock(true)
        onExited: Core.ShellState.setHoverClock(false)
        onClicked: Core.ShellState.toggle("calendar")
        onWheel: (wheel) => {
            const dir = wheel.angleDelta.y > 0 ? "e-1" : "e+1"
            Hyprland.dispatch(
                Hyprland.usingLua
                    ? `hl.dsp.focus({ workspace = "${dir}" })`
                    : `workspace ${dir}`
            )
        }
    }
}
