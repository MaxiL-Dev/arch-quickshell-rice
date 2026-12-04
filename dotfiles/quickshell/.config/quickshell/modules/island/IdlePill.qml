import QtQuick
import qs.config
import qs.core as Core

Item {
    id: root

    property bool isIdleHovered: false
    property string timeText: ""

    implicitWidth: Config.gameMode ? 92 : (isIdleHovered ? 112 : Config.collapsedWidth)
    implicitHeight: Config.gameMode ? 26 : (isIdleHovered ? 44 : Config.collapsedHeight)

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
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        text: root.timeText
        font.family: Theme.fonts.ui
        font.italic: false
        font.pixelSize: 16
        font.weight: Font.DemiBold
        color: Theme.fg
        scale: Config.gameMode ? 0.85 : (root.isIdleHovered ? 1.12 : 1.0)

        Behavior on scale {
            NumberAnimation {
                duration: Config.reducedMotion ? 100 : 360
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }
    }
}
