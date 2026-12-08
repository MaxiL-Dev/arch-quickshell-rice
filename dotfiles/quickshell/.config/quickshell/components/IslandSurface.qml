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
}
