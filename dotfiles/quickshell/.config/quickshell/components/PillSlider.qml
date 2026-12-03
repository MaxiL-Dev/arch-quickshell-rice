import QtQuick
import QtQuick.Layouts
import qs.config

Item {
    id: root

    property real value: 0.0 // 0.0 to 1.0
    property string icon: ""
    property string label: ""
    property bool muted: false
    property bool showPercent: true
    property bool hasSubmenu: false
    property color fillColor: muted ? Theme.urgent : Theme.accent
    property int pillHeight: 36

    signal moved(real newValue)
    signal iconClicked()
    signal submenuClicked()

    readonly property real clampedValue: Math.max(0.0, Math.min(1.0, value))
    readonly property int percent: Math.round(clampedValue * 100)

    implicitWidth: 260
    implicitHeight: pillHeight

    RowLayout {
        anchors.fill: parent
        spacing: 8

        Rectangle {
            id: track
            Layout.fillWidth: true
            Layout.fillHeight: true
            radius: height / 2
            color: Theme.surface
            border.width: 1
            border.color: dragArea.containsMouse ? Theme.accent : Theme.border
            clip: true

            Behavior on border.color {
                enabled: !Config.reducedMotion
                ColorAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
            }

            Rectangle {
                id: fill
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(0, parent.width * root.clampedValue)
                radius: height / 2
                color: root.fillColor
                opacity: root.muted ? 0.45 : 0.85

                Behavior on width {
                    enabled: !dragArea.pressed && !Config.reducedMotion
                    NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic }
                }
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8

                Text {
                    id: iconText
                    visible: root.icon !== ""
                    text: root.icon
                    font.family: Theme.iconFontFamily
                    font.pixelSize: Theme.fontSizeMd
                    color: root.clampedValue > 0.14 && !root.muted ? Theme.accentFg : Theme.fg
                }

                Text {
                    visible: root.label !== ""
                    text: root.label
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    color: root.clampedValue > 0.45 && !root.muted ? Theme.accentFg : Theme.fg
                }

                Item {
                    visible: root.label === ""
                    Layout.fillWidth: true
                }

                Text {
                    visible: root.showPercent
                    text: root.percent + "%"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSm
                    font.bold: true
                    color: root.clampedValue > 0.88 && !root.muted ? Theme.accentFg : Theme.fg
                }
            }

            MouseArea {
                id: dragArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor

                function updateFromMouse(mx) {
                    if (mx <= 34 && root.icon !== "" && !pressed) {
                        return
                    }
                    const next = Math.max(0.0, Math.min(1.0, mx / Math.max(1, track.width)))
                    root.moved(next)
                }

                onPressed: (mouse) => {
                    if (mouse.x <= 34 && root.icon !== "") {
                        root.iconClicked()
                    } else {
                        updateFromMouse(mouse.x)
                    }
                }

                onPositionChanged: (mouse) => {
                    if (pressed) {
                        const next = Math.max(0.0, Math.min(1.0, mouse.x / Math.max(1, track.width)))
                        root.moved(next)
                    }
                }

                onWheel: (wheel) => {
                    const delta = wheel.angleDelta.y > 0 ? 0.05 : -0.05
                    const next = Math.max(0.0, Math.min(1.0, root.clampedValue + delta))
                    root.moved(next)
                }
            }
        }

        IconButton {
            visible: root.hasSubmenu
            size: root.pillHeight
            icon: "󰅂"
            iconSize: Theme.fontSizeMd
            onClicked: root.submenuClicked()
        }
    }
}
