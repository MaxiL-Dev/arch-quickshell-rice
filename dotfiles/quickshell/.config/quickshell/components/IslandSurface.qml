import QtQuick
import qs.config

Rectangle {
    id: root

    property bool topFlat: false
    property bool elevated: false
    property bool swellMode: false
    property real cornerRadius: Theme.radiusLg
    property int animDuration: -1

    color: Theme.bgAlpha
    opacity: 1.0
    border.color: elevated ? Theme.border : "transparent"
    border.width: elevated ? 1 : 0

    radius: cornerRadius
    antialiasing: true
    topLeftRadius: topFlat ? 0 : radius
    topRightRadius: topFlat ? 0 : radius
    bottomLeftRadius: radius
    bottomRightRadius: radius

    Behavior on color {
        enabled: !Config.reducedMotion
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    Behavior on border.color {
        enabled: !Config.reducedMotion
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    Behavior on radius {
        NumberAnimation {
            duration: root.animDuration >= 0
                ? root.animDuration
                : (root.swellMode
                    ? (Config.reducedMotion ? 100 : 360)
                    : (Config.reducedMotion ? 120 : 420))
            easing.type: Config.reducedMotion ? Easing.OutCubic : Easing.BezierSpline
            easing.bezierCurve: [0.22, 1.0, 0.36, 1.0, 1.0, 1.0]
        }
    }
}
