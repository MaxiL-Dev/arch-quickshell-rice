import QtQuick
import qs.config
import qs.core as Core

Item {
    id: root

    property bool isIdleHovered: false
    property bool isGameBarHovered: false
    property string timeText: ""

    readonly property real uiScale: Config.islandScale
    readonly property int gameBarH: Math.round(Config.gameModeBarHeight * uiScale)
    readonly property int effectiveHeight: Math.round(Config.islandHeight * uiScale)
    readonly property int effectiveWidth: Math.round(Config.islandCollapsedWidth * uiScale)
    readonly property int gameClockWidth: Math.round(Math.min(Config.islandCollapsedWidth, 68) * uiScale)

    implicitWidth: Config.gameMode
        ? gameClockWidth
        : (isIdleHovered ? (effectiveWidth + Math.round(20 * uiScale)) : effectiveWidth)
    implicitHeight: Config.gameMode
        ? gameBarH
        : (isIdleHovered ? (effectiveHeight + Math.round(10 * uiScale)) : effectiveHeight)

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

    // Subtle hover pill when integrated inside the Game Mode bar
    Rectangle {
        anchors.centerIn: parent
        width: Math.max(48, Math.round(clockText.implicitWidth * Config.gameModeIconScale + 18 * root.uiScale))
        height: Math.max(16, root.gameBarH - Math.round(4 * root.uiScale))
        radius: Math.round(height / 2)
        color: Theme.colors.surface
        opacity: (Config.gameMode && root.isGameBarHovered) ? 1.0 : 0.0
        visible: opacity > 0.01

        Behavior on opacity {
            enabled: !Config.reducedMotion
            NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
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
        font.pixelSize: Config.gameMode
            ? Math.max(11, Math.round(Config.gameModeBarHeight * 0.62 * root.uiScale))
            : Math.max(11, Math.round(Config.islandHeight * 0.47 * root.uiScale))
        font.weight: Font.DemiBold
        color: Theme.fg
        scale: Config.gameMode ? Config.gameModeIconScale : (root.isIdleHovered ? 1.12 : 1.0)

        Behavior on scale {
            NumberAnimation {
                duration: Config.reducedMotion ? 100 : 360
                easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
                easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
            }
        }
    }
}
