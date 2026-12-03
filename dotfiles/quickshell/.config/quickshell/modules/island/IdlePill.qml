import QtQuick
import Quickshell.Hyprland
import qs.config
import qs.core as Core

Item {
    id: root

    readonly property bool hovered: pillMouse.containsMouse
    readonly property bool isIdleHovered: Config.stageLiftOnHover
        && Core.ShellState.activeMode === "idle"
        && hovered

    property string timeText: ""

    implicitWidth: isIdleHovered ? 112 : Config.collapsedWidth
    implicitHeight: isIdleHovered ? 44 : Config.collapsedHeight

    function updateClock() {
        timeText = Core.DateUtils.formatTime(new Date())
    }

    Component.onCompleted: updateClock()

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.updateClock()
    }

    // Centered clock only (no date swap, no color/border change on hover)
    Text {
        id: clockText
        anchors.centerIn: parent
        text: root.timeText
        font.family: Theme.fontFamily
        font.pixelSize: 13
        font.weight: Font.DemiBold
        font.letterSpacing: 0.3
        color: Theme.fg
        scale: root.isIdleHovered ? 1.12 : 1.0

        Behavior on scale {
            NumberAnimation {
                duration: Config.reducedMotion ? 100 : 180
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.OutBack
                easing.overshoot: 1.15
            }
        }
    }

    MouseArea {
        id: pillMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: Core.ShellState.activeMode === "idle"
        cursorShape: Qt.PointingHandCursor
        onClicked: Core.ShellState.open("clockWeek")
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
