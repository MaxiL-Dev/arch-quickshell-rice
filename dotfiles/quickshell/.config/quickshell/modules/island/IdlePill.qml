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

    implicitWidth: Math.max(Config.collapsedWidth, contentRow.implicitWidth + Config.innerPadding * 2)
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

        // Current time (HH:mm)
        Text {
            text: root.timeText
            font.family: Theme.fontFamily
            font.pixelSize: 13
            font.weight: Font.DemiBold
            font.letterSpacing: 0.3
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
                font.weight: Font.DemiBold
                font.letterSpacing: 0.3
                color: Theme.fgMuted
                opacity: root.showDate ? 1.0 : 0.0

                Behavior on opacity {
                    enabled: !Config.reducedMotion
                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }
            }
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
