import QtQuick
import qs.config

Rectangle {
    id: root

    property bool topFlat: false
    property bool elevated: false
    property bool swellMode: false
    property int cornerRadius: Theme.radiusLg

    color: Theme.bgAlpha
    opacity: 1.0
    border.color: elevated ? Theme.border : "transparent"
    border.width: elevated ? 1 : 0

    radius: cornerRadius
    topLeftRadius: topFlat ? 0 : cornerRadius
    topRightRadius: topFlat ? 0 : cornerRadius
    bottomLeftRadius: cornerRadius
    bottomRightRadius: cornerRadius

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
            duration: root.swellMode
                ? (Config.reducedMotion ? 100 : 180)
                : (Config.reducedMotion ? 120 : 240)
            easing.type: root.swellMode && !Config.reducedMotion ? Easing.OutBack : Easing.OutCubic
            easing.overshoot: 1.15
        }
    }
}
