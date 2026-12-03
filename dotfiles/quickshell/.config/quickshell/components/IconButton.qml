import QtQuick
import qs.config

Rectangle {
    id: root

    property string icon: ""
    property int size: 32
    property int iconSize: Theme.fontSizeMd
    property bool active: false
    property bool interactive: true
    property color activeColor: Theme.accent
    property color activeFgColor: Theme.accentFg
    property color idleColor: Theme.surface
    property color hoverColor: Theme.surfaceHover
    property color iconColor: Theme.fg
    property real borderWidth: 1
    property color borderColor: active ? activeColor : Theme.border

    signal clicked()
    signal rightClicked()

    readonly property bool hovered: mouseArea.containsMouse

    implicitWidth: size
    implicitHeight: size
    radius: size / 2

    color: active ? activeColor : (hovered ? hoverColor : idleColor)
    border.width: borderWidth
    border.color: borderColor
    scale: mouseArea.pressed && !Config.reducedMotion ? 0.94 : 1.0

    Behavior on color {
        enabled: !Config.reducedMotion
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    Behavior on border.color {
        enabled: !Config.reducedMotion
        ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
    }

    Behavior on scale {
        enabled: !Config.reducedMotion
        NumberAnimation { duration: 90; easing.type: Easing.OutCubic }
    }

    Text {
        id: glyph
        anchors.centerIn: parent
        visible: root.icon !== ""
        text: root.icon
        font.family: Theme.iconFontFamily
        font.pixelSize: root.iconSize
        color: root.active ? root.activeFgColor : root.iconColor

        Behavior on color {
            enabled: !Config.reducedMotion
            ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
        }
    }

    MouseArea {
        id: mouseArea
        anchors.fill: parent
        enabled: root.interactive
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.interactive ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: (mouse) => {
            if (mouse.button === Qt.RightButton) {
                root.rightClicked()
            } else {
                root.clicked()
            }
        }
    }
}
